"""Reads `dconf dump /` and keeps what is worth restoring.

This repository is public, so only the listed parts are saved, and keys that
hold histories, places or window titles are left out.
"""
import os
import re
import sys

KEEP = (
    'org/gnome/desktop/a11y',
    'org/gnome/desktop/app-folders',
    'org/gnome/desktop/background',
    'org/gnome/desktop/calendar',
    'org/gnome/desktop/input-sources',
    'org/gnome/desktop/interface',
    'org/gnome/desktop/peripherals',
    'org/gnome/desktop/screensaver',
    'org/gnome/desktop/sound',
    'org/gnome/desktop/wm',
    'org/gnome/mutter',
    'org/gnome/nautilus/icon-view',
    'org/gnome/nautilus/list-view',
    'org/gnome/nautilus/preferences',
    'org/gnome/settings-daemon/plugins',
    'org/gnome/shell',
    'org/gnome/terminal',
)
SKIP = ('org/gnome/shell/weather', 'org/gnome/shell/world-clocks')
SKIP_KEY = re.compile(r'history|saved-windows|coordinates|location|recent|^last-|-last-')
# Longer values are usually something an extension recorded, not a setting
MAX_LENGTH = 4000


def inside(section, parents):
    return any(section == p or section.startswith(f'{p}/') for p in parents)


def main():
    home = os.path.expanduser('~')
    section, wanted, printed = '', False, False
    for line in sys.stdin:
        line = line.rstrip('\n')
        if line.startswith('['):
            section, printed = line.strip('[]'), False
            wanted = inside(section, KEEP) and not inside(section, SKIP)
            continue
        key, separator, value = line.partition('=')
        if not (wanted and separator) or SKIP_KEY.search(key) or len(value) > MAX_LENGTH:
            continue
        if not printed:
            print(f'[{section}]')
            printed = True
        print(f"{key}={value.replace(home, '@HOME@')}")


main()
