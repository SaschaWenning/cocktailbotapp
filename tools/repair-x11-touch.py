#!/usr/bin/env python3
"""Undo the X11 device override from 2.8.7 without changing the app build."""
from pathlib import Path
import os
import shutil


def repair(root=Path('/')):
    for relative in ('opt/cocktailbot/raspberry/start-kiosk.sh',
                     'opt/cocktailbot/source/raspberry/start-kiosk.sh'):
        path = root / relative
        if not path.is_file():
            continue
        original = path.read_text(encoding='utf-8')
        updated = ''.join(line for line in original.splitlines(keepends=True)
                          if '"${TOUCH_DEVICE_ARGS[@]}"' not in line)
        if updated == original:
            continue
        backup = path.with_name(path.name + '.before-x11-repair')
        if not backup.exists():
            shutil.copy2(path, backup)
        path.write_text(updated, encoding='utf-8', newline='\n')
        print(f'Chromium-Geraetezuweisung entfernt: {path}')

    rule = root / 'etc/X11/xorg.conf.d/99-cocktailbot-touch.conf'
    if rule.is_file() and rule.read_bytes().startswith(
            b'# Managed by CocktailBot; native XInput2 touch for this panel only.'):
        disabled = rule.with_name(rule.name + '.disabled-2.8.7')
        if not disabled.exists():
            shutil.copy2(rule, disabled)
        backup = rule.with_name(rule.name + '.cocktailbot-touch.bak')
        if backup.is_file():
            shutil.copy2(backup, rule)
        else:
            rule.unlink()
        print('X11-Treiberregel aus 2.8.7 zurueckgenommen.')


if __name__ == '__main__':
    if hasattr(os, 'geteuid') and os.geteuid() != 0:
        raise SystemExit('Bitte mit sudo python3 starten.')
    repair()
    print('Fertig. Anschliessend sudo reboot ausfuehren.')
