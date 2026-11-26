#!/usr/bin/env python3
"""Package a native Linux x64 Release bundle for Debian-based systems."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent.parent
APP = 'io.github.denuczi.mikiosk'
REQUIRED = (
    'mikiosk', 'lib/libflutter_linux_gtk.so', 'lib/libapp.so',
    'data/icudtl.dat', 'data/mikiosk.png',
    'data/flutter_assets/AssetManifest.bin',
    'data/flutter_assets/assets/audio/pos-add.wav',
    'data/flutter_assets/assets/branding/mikiosk-symbol.png',
    'data/flutter_assets/assets/fonts/pdf/NotoSans-Regular.ttf',
    'data/flutter_assets/assets/fonts/pdf/NotoSans-Bold.ttf',
    f'share/applications/{APP}.desktop',
    *(f'share/icons/hicolor/{size}x{size}/apps/{APP}.png'
      for size in (16, 32, 48, 128, 256)),
)


def deb_version(pubspec):
    match = re.search(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)\s*$',
                      pubspec, re.MULTILINE)
    if not match:
        raise ValueError('Expected a stable pubspec version like 1.0.0+1')
    return f'{match[1]}-{match[2]}'


def validate_maintainer(value):
    if not re.fullmatch(r'[^<>\r\n]+ <[^<>\s@]+@[^<>\s@]+>', value):
        raise ValueError('Use the real maintainer identity: Name <email>')
    return value


def elf_type(path):
    with path.open('rb') as stream:
        header = stream.read(20)
    if not header.startswith(b'\x7fELF'):
        return None
    if len(header) < 20 or header[4:6] != b'\x02\x01':
        raise ValueError(f'Not a little-endian 64-bit ELF: {path}')
    kind, machine = struct.unpack_from('<HH', header, 16)
    if machine != 62:
        raise ValueError(f'Not an amd64 ELF: {path}')
    return kind


def prepare(bundle, stage):
    missing = [name for name in REQUIRED if not (bundle / name).is_file()]
    if missing:
        raise ValueError(f'Incomplete release bundle: {missing}')
    if elf_type(bundle / 'mikiosk') not in (2, 3):
        raise ValueError('Runner is not an amd64 ELF executable')
    for name in ('lib/libapp.so', 'lib/libflutter_linux_gtk.so'):
        if elf_type(bundle / name) != 3:
            raise ValueError(f'Expected amd64 shared library: {name}')
    install = stage / 'usr/lib/mikiosk'
    # Copy the entire runtime, including native assets and bundled licenses.
    shutil.copytree(bundle, install,
                    ignore=lambda directory, names: ['share'] if Path(directory) == bundle else [])
    shutil.copytree(bundle / 'share', stage / 'usr/share')
    desktop = stage / f'usr/share/applications/{APP}.desktop'
    entry = desktop.read_text(encoding='utf-8')
    if entry.count('Exec=mikiosk\n') != 1:
        raise ValueError('Unexpected desktop launcher')
    desktop.write_text(entry.replace('Exec=mikiosk\n', 'Exec=/usr/bin/mikiosk\n'),
                       encoding='utf-8')
    launcher = stage / 'usr/bin/mikiosk'
    launcher.parent.mkdir(parents=True)
    launcher.write_text('#!/bin/sh\nexec /usr/lib/mikiosk/mikiosk "$@"\n', encoding='utf-8')
    launcher.chmod(0o755)
    doc = stage / 'usr/share/doc/mikiosk'
    doc.mkdir(parents=True, exist_ok=True)
    shutil.copy2(ROOT / 'LICENSE', doc / 'copyright')
    (stage / 'DEBIAN').mkdir()
    # Do not ship permissions allowing writes by other users, setuid, or setgid.
    for path in stage.rglob('*'):
        path.chmod(0o755 if path.is_dir() or path.stat().st_mode & 0o111 else 0o644)
    (install / 'mikiosk').chmod(0o755)
    return install


def dependencies(work, stage, install, maintainer):
    control = work / 'debian/control'
    control.write_text(f'Source: mikiosk\nSection: utils\nPriority: optional\n'
                       f'Maintainer: {maintainer}\n\nPackage: mikiosk\n'
                       'Architecture: amd64\nDescription: Mikiosk point of sale\n',
                       encoding='utf-8')
    binaries = [p for p in sorted(install.rglob('*'))
                if p.is_file() and elf_type(p) in (2, 3)]
    multiarch = subprocess.check_output(['dpkg-architecture', '-aamd64', '-qDEB_HOST_MULTIARCH'],
                                        text=True).strip()
    lib_dirs = sorted({p.parent for p in binaries if p != install / 'mikiosk'})
    args = ['dpkg-shlibdeps', '-O', f'-S{stage.relative_to(work)}',
            *(f'-l{p.relative_to(work)}' for p in lib_dirs),
            f'-l/usr/lib/{multiarch}',
            *(f'-e{p.relative_to(work)}' for p in binaries)]
    output = subprocess.check_output(args, cwd=work, text=True)
    lines = [line.removeprefix('shlibs:Depends=') for line in output.splitlines()
             if line.startswith('shlibs:Depends=')]
    if len(lines) != 1 or not lines[0].strip():
        raise ValueError(f'Could not resolve native dependencies: {output}')
    return lines[0]


def package(bundle, output, version, maintainer):
    validate_maintainer(maintainer)
    if subprocess.check_output(['dpkg', '--print-architecture'], text=True).strip() != 'amd64':
        raise ValueError('Build this package on a native amd64 Debian/Ubuntu system')
    output.mkdir(parents=True, exist_ok=True)
    target = output / f'mikiosk_{version}_amd64.deb'
    checksum = target.with_suffix('.deb.sha256')
    if target.exists() or checksum.exists():
        raise FileExistsError('Refusing to overwrite an existing package or checksum')
    with tempfile.TemporaryDirectory(prefix='mikiosk-deb-', dir=output) as directory:
        work = Path(directory)
        stage = work / 'debian/mikiosk'
        install = prepare(bundle, stage)
        depends = dependencies(work, stage, install, maintainer)
        size = sum((p.stat().st_size + 1023) // 1024 for p in stage.rglob('*') if p.is_file())
        (stage / 'DEBIAN/control').write_text(
            f'Package: mikiosk\nVersion: {version}\nSection: utils\nPriority: optional\n'
            f'Architecture: amd64\nMaintainer: {maintainer}\nInstalled-Size: {size}\n'
            f'Depends: {depends}\nRecommends: libcanberra-pulse\n'
            'Homepage: https://github.com/denuczi/mikiosk\n'
            'Description: Offline point of sale for small retail businesses\n'
            ' Manage products, stock, purchases, sales and customer accounts locally.\n',
            encoding='utf-8')
        temporary = work / target.name
        subprocess.run(['dpkg-deb', '--root-owner-group', '--build', str(stage), str(temporary)], check=True)
        actual = subprocess.check_output(['dpkg-deb', '-f', str(temporary), 'Version'], text=True).strip()
        if actual != version:
            raise ValueError('Unexpected package version')
        with temporary.open('rb') as stream:
            digest = hashlib.file_digest(stream, 'sha256').hexdigest()
        temporary.rename(target)
        checksum.write_text(f'{digest}  {target.name}\n', encoding='ascii')
    print(f'Package: {target}\nDepends: {depends}\nSHA256: {digest}')
    return target


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bundle', type=Path, default=ROOT / 'build/linux/x64/release/bundle')
    parser.add_argument('--output', type=Path, default=ROOT / 'build/deb')
    parser.add_argument('--maintainer', required=True, type=validate_maintainer)
    args = parser.parse_args()
    if os.name != 'posix' or not Path('/etc/debian_version').is_file():
        parser.error('Use a native Debian-based build system')
    package(args.bundle.resolve(strict=True), args.output.resolve(),
            deb_version((ROOT / 'pubspec.yaml').read_text(encoding='utf-8')), args.maintainer)


if __name__ == '__main__':
    main()
