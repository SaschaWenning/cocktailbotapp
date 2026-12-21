#!/usr/bin/env bash
# Read-only diagnostics. Does not read keystrokes or alter device settings.
set -u
printf '\nCocktailBot-Version\n'
cat /opt/cocktailbot/source/VERSION 2>/dev/null || true
printf '\nGrafische Sitzungen\n'
loginctl list-sessions --no-legend 2>/dev/null || true
printf '\nGrafikprozesse\n'
ps -e -o comm= | sort -u | grep -E '^(labwc|wayfire|Xorg|Xwayland)$' || true
printf '\nTouch- und Eingabegeraete\n'
grep -E 'Name=|Handlers=' /proc/bus/input/devices 2>/dev/null || true
printf '\nChromium\n'
chromium --version 2>/dev/null || chromium-browser --version 2>/dev/null || true
printf '\nX11-Touchgeraet und Eingabeklassen\n'
if command -v xinput >/dev/null 2>&1 && pgrep -x Xorg >/dev/null 2>&1; then
  DISPLAY="${DISPLAY:-:0}" XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}" \
    xinput list --long 'QDtech MPI7003' 2>/dev/null || true
  DISPLAY="${DISPLAY:-:0}" XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}" \
    xinput list-props 'QDtech MPI7003' 2>/dev/null || true
fi
printf '\nX11-Regel\n'
cat /etc/X11/xorg.conf.d/99-cocktailbot-touch.conf 2>/dev/null || true
printf '\nlabwc-Touchkonfiguration\n'
python3 - <<'PY'
from pathlib import Path
from xml.dom import minidom
for path in [Path.home()/'.config/labwc/rc.xml', Path('/etc/xdg/labwc/rc.xml')]:
    if not path.is_file():
        continue
    print(path)
    try:
        root = minidom.parse(str(path)).documentElement
        print('XML-Wurzel:', root.tagName)
        for node in root.getElementsByTagName('touch'):
            print(node.toxml())
    except Exception as error:
        print('Nicht lesbar:', error)
PY
