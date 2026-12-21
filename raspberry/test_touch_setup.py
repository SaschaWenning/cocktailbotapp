"""Touch configuration tests use temporary files, never desktop configuration."""

import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from xml.dom import minidom

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("touch_setup", ROOT / "tools/configure-touch.py")
touch = importlib.util.module_from_spec(spec)
spec.loader.exec_module(touch)


class TouchSetupTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.folder = Path(self.temporary.name)
        self.config = self.folder / "user/labwc/rc.xml"

    def test_device_mapping_comments_and_other_settings_survive(self):
        source = b'''<labwc_config><!-- keep me --><theme><name>Custom</name></theme>
        <touch deviceName="USB Touch" mapToOutput="HDMI-A-1" mouseEmulation="yes"/>
        <libinput><device category="touch"><calibrationMatrix>1 0 0 0 1 0</calibrationMatrix></device></libinput>
        </labwc_config>'''
        result = touch.native_touch_xml(source)
        root = minidom.parseString(result).documentElement
        devices = touch.elements(root, "touch")
        self.assertEqual(len(devices), 2)
        self.assertEqual(devices[0].getAttribute("mapToOutput"), "HDMI-A-1")
        self.assertEqual(devices[0].getAttribute("deviceName"), "USB Touch")
        self.assertTrue(all(d.getAttribute("mouseEmulation") == "no" for d in devices))
        self.assertIn(b"<!-- keep me -->", result)
        self.assertIn(b"<name>Custom</name>", result)
        self.assertIn(b"1 0 0 0 1 0", result)

    def test_element_style_and_device_override_are_both_changed(self):
        result = touch.native_touch_xml(b'''<labwc_config>
        <touch><mouseEmulation>yes</mouseEmulation></touch>
        <touch><deviceName>Panel</deviceName><mouseEmulation>yes</mouseEmulation></touch>
        </labwc_config>''')
        root = minidom.parseString(result).documentElement
        devices = touch.elements(root, "touch")
        self.assertEqual(len(devices), 2)
        for device in devices:
            self.assertEqual(touch.elements(device, "mouseEmulation")[0].firstChild.data, "no")
        self.assertEqual(touch.native_touch_xml(result), result)

    def test_existing_native_config_is_not_rewritten(self):
        original = b'<labwc_config>\n  <touch mouseEmulation="no"/>\n</labwc_config>\n'
        self.config.parent.mkdir(parents=True)
        self.config.write_bytes(original)
        self.assertFalse(touch.configure(self.config, []))
        self.assertEqual(self.config.read_bytes(), original)
        self.assertEqual(list(self.config.parent.iterdir()), [self.config])

    def test_inherited_system_settings_are_copied_and_backed_up(self):
        defaults = self.folder / "default.xml"
        original = b'<labwc_config><keyboard><keybind key="W-r"/></keyboard><touch mouseEmulation="yes"/></labwc_config>'
        defaults.write_bytes(original)
        self.assertTrue(touch.configure(self.config, [defaults]))
        self.assertEqual(defaults.read_bytes(), original)
        self.assertIn(b'key="W-r"', self.config.read_bytes())
        backup = self.config.with_name("rc.xml.cocktailbot-touch.bak")
        self.assertEqual(backup.read_bytes(), original)
        self.assertFalse(touch.configure(self.config, [defaults]))
        self.assertEqual(backup.read_bytes(), original)

    def test_existing_user_file_takes_precedence_and_first_backup_survives(self):
        self.config.parent.mkdir(parents=True)
        original = b'<labwc_config><theme><name>User</name></theme></labwc_config>'
        self.config.write_bytes(original)
        defaults = self.folder / "default.xml"
        defaults.write_bytes(b'<labwc_config><theme><name>System</name></theme></labwc_config>')
        touch.configure(self.config, [defaults])
        self.assertIn(b"User", self.config.read_bytes())
        self.assertNotIn(b"System", self.config.read_bytes())
        self.config.write_bytes(self.config.read_bytes().replace(b'mouseEmulation="no"', b'mouseEmulation="yes"'))
        touch.configure(self.config, [defaults])
        self.assertEqual(self.config.with_name("rc.xml.cocktailbot-touch.bak").read_bytes(), original)

    def test_invalid_xml_is_left_completely_untouched(self):
        self.config.parent.mkdir(parents=True)
        self.config.write_bytes(b'<labwc_config><broken>')
        before = self.config.read_bytes()
        with self.assertRaises(Exception):
            touch.configure(self.config, [])
        self.assertEqual(self.config.read_bytes(), before)
        self.assertEqual(list(self.config.parent.iterdir()), [self.config])

    def test_empty_install_creates_native_touch_default(self):
        self.assertTrue(touch.configure(self.config, []))
        self.assertIn(b'mouseEmulation="no"', self.config.read_bytes())
        self.assertFalse(touch.configure(self.config, []))

    def test_namespace_and_both_setting_styles_remain_consistent(self):
        result = touch.native_touch_xml(b'''<l:labwc_config xmlns:l="urn:labwc">
        <l:touch mouseEmulation="yes"><l:mouseEmulation>yes</l:mouseEmulation></l:touch>
        </l:labwc_config>''')
        root = minidom.parseString(result).documentElement
        device = touch.elements(root, "touch")[0]
        self.assertEqual(root.namespaceURI, "urn:labwc")
        self.assertEqual(device.getAttribute("mouseEmulation"), "no")
        self.assertEqual(touch.elements(device, "mouseEmulation")[0].firstChild.data, "no")

    def test_raspberry_pi_openbox_compatibility_root_is_supported(self):
        original = b'''<openbox_config xmlns="http://openbox.org/3.4/rc">
        <theme><name>PiXnoir</name></theme>
        <touch deviceName="USB Touch" mouseEmulation="yes"/>
        </openbox_config>'''
        result = touch.native_touch_xml(original)
        root = minidom.parseString(result).documentElement
        self.assertEqual(root.tagName, "openbox_config")
        self.assertEqual(root.namespaceURI, "http://openbox.org/3.4/rc")
        self.assertIn(b"PiXnoir", result)
        self.assertTrue(all(node.getAttribute("mouseEmulation") == "no"
                            for node in touch.elements(root, "touch")))
        self.assertEqual(touch.native_touch_xml(result), result)

    def test_browser_uses_the_graphical_session_even_when_display_is_also_set(self):
        bash = Path("C:/Program Files/Git/bin/bash.exe") if os.name == "nt" else shutil.which("bash")
        if not bash or not Path(bash).exists():
            self.skipTest("bash unavailable")
        cases = [
            ({"XDG_SESSION_TYPE": "wayland", "WAYLAND_DISPLAY": "wayland-0", "DISPLAY": ":0"}, "wayland"),
            ({"WAYLAND_DISPLAY": "wayland-1", "DISPLAY": ":0"}, "wayland"),
            ({"XDG_SESSION_TYPE": "x11", "DISPLAY": ":0", "WAYLAND_DISPLAY": "stale"}, "x11"),
            ({"DISPLAY": ":0"}, "x11"),
            ({}, "auto"),
        ]
        for settings, expected in cases:
            with self.subTest(settings=settings):
                environment = dict(os.environ)
                for key in ("XDG_SESSION_TYPE", "WAYLAND_DISPLAY", "DISPLAY"):
                    environment.pop(key, None)
                environment.update(settings)
                result = subprocess.run([str(bash), "-c",
                    'source "$1"; cocktailbot_browser_platform', "touch-test",
                    (ROOT / "raspberry/kiosk-input.sh").as_posix()],
                    env=environment, capture_output=True, text=True, check=True)
                self.assertEqual(result.stdout.strip(), expected)

    def test_x11_rule_only_matches_touch_panel_and_preserves_backup(self):
        config = self.folder / "xorg/99-cocktailbot-touch.conf"
        config.parent.mkdir()
        config.write_bytes(b"# original custom rule\n")
        self.assertTrue(touch.configure_x11(config))
        result = config.read_text()
        self.assertIn('MatchProduct "QDtech MPI7003"', result)
        self.assertIn('MatchIsTouchscreen "on"', result)
        self.assertIn('Driver "libinput"', result)
        self.assertNotIn('CalibrationMatrix', result)
        self.assertFalse(touch.configure_x11(config))
        self.assertEqual(config.with_name(config.name + '.cocktailbot-touch.bak').read_bytes(),
                         b"# original custom rule\n")

    def test_x11_browser_id_is_dynamic_and_never_used_for_wayland(self):
        bash = Path("C:/Program Files/Git/bin/bash.exe") if os.name == "nt" else shutil.which("bash")
        if not bash or not Path(bash).exists():
            self.skipTest("bash unavailable")
        for session, value, expected in [('x11', '6', '6'), ('x11', '17', '17'),
                                         ('x11', 'bad', ''), ('x11', '6\\n17', ''),
                                         ('wayland', '6', '')]:
            result = subprocess.run([str(bash), '-c',
                'source "$1"; '
                'XDG_SESSION_TYPE="$2"; DISPLAY=:0; '
                '[[ "$2" == wayland ]] && WAYLAND_DISPLAY=wayland-0; '
                'xinput() { printf "%b\\n" "$TEST_TOUCH_ID"; }; cocktailbot_x11_touch_id',
                'touch-test', (ROOT / 'raspberry/kiosk-input.sh').as_posix(), session],
                env={**os.environ, 'TEST_TOUCH_ID': value},
                capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout.strip(), expected)


if __name__ == "__main__":
    unittest.main()
