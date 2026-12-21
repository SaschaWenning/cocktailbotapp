import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location('repair_x11',
    Path(__file__).resolve().parents[1] / 'tools/repair-x11-touch.py')
repair_module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(repair_module)


class X11RepairTests(unittest.TestCase):
    def test_removes_only_device_argument_and_keeps_guards_and_backups(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            paths = [root / 'opt/cocktailbot/raspberry/start-kiosk.sh',
                     root / 'opt/cocktailbot/source/raspberry/start-kiosk.sh']
            original = '#!/bin/bash\n"$BROWSER" \\\n  "${TOUCH_DEVICE_ARGS[@]}" \\\n  --touch-events=enabled\n'
            for path in paths:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(original)
            rule = root / 'etc/X11/xorg.conf.d/99-cocktailbot-touch.conf'
            rule.parent.mkdir(parents=True)
            rule.write_bytes(b'# Managed by CocktailBot; native XInput2 touch for this panel only.\n')
            repair_module.repair(root)
            for path in paths:
                self.assertNotIn('"${TOUCH_DEVICE_ARGS[@]}"', path.read_text())
                self.assertIn('--touch-events=enabled', path.read_text())
                self.assertEqual(path.with_name(path.name + '.before-x11-repair').read_text(), original)
            self.assertFalse(rule.exists())
            repair_module.repair(root)
            self.assertEqual(paths[0].with_name(paths[0].name + '.before-x11-repair').read_text(), original)
