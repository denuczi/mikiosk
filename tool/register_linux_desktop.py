#!/usr/bin/env python3
"""Register an existing Mikiosk Linux bundle for the current desktop user."""
import argparse
import os
from pathlib import Path
import tempfile

APP = 'io.github.denuczi.mikiosk'
SIZES = (16, 32, 48, 128, 256)


def write_atomic(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
            temp = Path(out.name)
            out.write(data)
        temp.chmod(0o644)
        os.replace(temp, path)
    finally:
        if temp is not None:
            temp.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bundle', required=True, type=Path)
    args = parser.parse_args()
    bundle = args.bundle.expanduser().resolve(strict=True)
    executable = bundle / 'mikiosk'
    if not executable.is_file() or not os.access(executable, os.X_OK):
        parser.error('Select a built bundle containing the executable mikiosk')
    # Desktop Exec has its own escaping rules. Refuse special paths rather
    # than accidentally interpreting field codes or shell-like characters.
    if any(c in str(executable) for c in '\n\r\t\\"`$%'):
        parser.error('Use a bundle path without control characters, \\, ", `, $ or %')
    xdg = os.environ.get('XDG_DATA_HOME')
    data = Path(xdg) if xdg else Path.home() / '.local/share'
    if not data.is_absolute():
        parser.error('XDG_DATA_HOME must be an absolute path')
    source = bundle / 'share'
    template = (source / 'applications' / f'{APP}.desktop').read_text(encoding='utf-8')
    if template.count('Exec=mikiosk\n') != 1:
        parser.error('Unexpected desktop entry')
    desktop = template.replace('Exec=mikiosk\n', f'Exec="{executable}"\n')
    # Load all assets before writing, so a missing source cannot partially register.
    icons = {Path(f'icons/hicolor/{size}x{size}/apps/{APP}.png'):
             (source / f'icons/hicolor/{size}x{size}/apps/{APP}.png').read_bytes()
             for size in SIZES}
    for relative, blob in icons.items():
        write_atomic(data / relative, blob)
    write_atomic(data / 'applications' / f'{APP}.desktop', desktop.encode('utf-8'))
    print(f'Registered {APP}: {executable}')
    print('If necessary, unpin the old shortcut and pin Mikiosk again.')


if __name__ == '__main__':
    main()
