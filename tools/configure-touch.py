#!/usr/bin/env python3
"""Enable native touch in labwc without discarding the user's configuration."""

import argparse
import os
from pathlib import Path
import stat
import sys
import tempfile
from xml.dom import Node, minidom


def elements(parent, name):
    return [child for child in parent.childNodes
            if child.nodeType == Node.ELEMENT_NODE
            and (child.localName or child.tagName) == name]


def native_touch_xml(data):
    document = minidom.parseString(data)
    root = document.documentElement
    if (root.localName or root.tagName) not in {"labwc_config", "openbox_config"}:
        raise ValueError("Kein unterstütztes labwc/openbox_config-Wurzelelement gefunden")
    touches = elements(root, "touch")
    has_default = False
    changed = False
    for touch in touches:
        device_names = [touch.getAttribute("deviceName")]
        device_names += ["".join(node.data for node in device.childNodes
                                if node.nodeType == Node.TEXT_NODE).strip()
                         for device in elements(touch, "deviceName")]
        has_default |= not any(device_names)
        child_settings = elements(touch, "mouseEmulation")
        if touch.hasAttribute("mouseEmulation") or not child_settings:
            if touch.getAttribute("mouseEmulation") != "no":
                touch.setAttribute("mouseEmulation", "no")
                changed = True
        for setting in child_settings:
            value = "".join(node.data for node in setting.childNodes
                            if node.nodeType == Node.TEXT_NODE).strip()
            if value != "no":
                for child in list(setting.childNodes):
                    setting.removeChild(child)
                setting.appendChild(document.createTextNode("no"))
                changed = True
    if not has_default:
        name = f"{root.prefix}:touch" if root.prefix else "touch"
        touch = document.createElementNS(root.namespaceURI, name)
        touch.setAttribute("mouseEmulation", "no")
        root.appendChild(document.createTextNode("\n  "))
        root.appendChild(touch)
        root.appendChild(document.createTextNode("\n"))
        changed = True
    # Avoid rewriting a configuration that is already correct.
    return document.toxml(encoding="utf-8") if changed else data


def configure(config, defaults):
    exists = config.exists()
    source = config if exists else next((p for p in defaults if p.is_file()), None)
    original = source.read_bytes() if source else b"<labwc_config/>\n"
    updated = native_touch_xml(original)
    if exists and updated == original:
        return False
    config.parent.mkdir(parents=True, exist_ok=True)
    backup = config.with_name(config.name + ".cocktailbot-touch.bak")
    if source and not backup.exists():
        # Exclusive creation preserves the first pre-update configuration.
        with backup.open("xb") as stream:
            stream.write(original)
    mode = stat.S_IMODE(config.stat().st_mode) if exists else 0o644
    fd, temporary = tempfile.mkstemp(prefix=".cocktailbot-touch-", dir=config.parent)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(updated)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(temporary, mode)
        os.replace(temporary, config)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", required=True, type=Path)
    parser.add_argument("--defaults", action="append", type=Path)
    parser.add_argument("--x11", action="store_true")
    args = parser.parse_args()
    if args.x11:
        configure_x11(args.config)
        print("CocktailBot Touch: X11-libinput-Regel für QDtech MPI7003 eingerichtet (nach Neustart).")
        return 0
    try:
        changed = configure(args.config, args.defaults or [Path("/etc/xdg/labwc/rc.xml")])
    except Exception as error:
        print(f"CocktailBot Touch: Konfiguration unverändert: {error}", file=sys.stderr)
        return 1
    print("CocktailBot Touch: native labwc-Touchbedienung "
          + ("eingerichtet (aktiv nach Neustart)." if changed else "bereits eingerichtet."))
    return 0


def configure_x11(config):
    # A separate, narrowly matched rule preserves existing calibration/rotation
    # options in other files and does not change ordinary mice or the desktop.
    updated = b'''# Managed by CocktailBot; native XInput2 touch for this panel only.
Section "InputClass"
    Identifier "CocktailBot QDtech native touch"
    MatchProduct "QDtech MPI7003"
    MatchIsTouchscreen "on"
    MatchDevicePath "/dev/input/event*"
    Driver "libinput"
EndSection
'''
    if config.exists() and config.read_bytes() == updated:
        return False
    config.parent.mkdir(parents=True, exist_ok=True)
    backup = config.with_name(config.name + ".cocktailbot-touch.bak")
    if config.exists() and not backup.exists():
        with backup.open("xb") as stream:
            stream.write(config.read_bytes())
    fd, temporary = tempfile.mkstemp(prefix=".cocktailbot-touch-", dir=config.parent)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(updated)
        os.chmod(temporary, 0o644)
        os.replace(temporary, config)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    return True


if __name__ == "__main__":
    raise SystemExit(main())
