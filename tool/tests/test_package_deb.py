import hashlib
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
import unittest

from tool.package_deb import APP, REQUIRED, deb_version, elf_type, package, prepare, validate_maintainer


def fake_elf(kind=3, machine=62):
    return b'\x7fELF\x02\x01' + bytes(10) + struct.pack('<HH', kind, machine)


def fixture(bundle):
    for name in REQUIRED:
        path = bundle / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(fake_elf() if name == 'mikiosk' or name.endswith('.so') else b'asset')
    (bundle / f'share/applications/{APP}.desktop').write_text('Exec=mikiosk\n', encoding='utf-8')
    (bundle / 'lib/extra.so').write_bytes(fake_elf())


class DebianPackagingTest(unittest.TestCase):
    def test_version_and_maintainer(self):
        self.assertEqual(deb_version('name: mikiosk\nversion: 1.2.3+4\n'), '1.2.3-4')
        for invalid in ('1.2.3', '1.2.3-rc.1+4', '1.2.3+0'):
            with self.assertRaises(ValueError):
                deb_version(f'version: {invalid}\n')
        with self.assertRaises(ValueError):
            validate_maintainer('Name <email@example.invalid>\nDepends: bad')

    def test_complete_bundle_and_launcher(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            bundle = root / 'bundle'
            fixture(bundle)
            stage = root / 'stage'
            install = prepare(bundle, stage)
            self.assertTrue((install / 'lib/extra.so').is_file())
            self.assertTrue((install / 'data/icudtl.dat').is_file())
            self.assertIn('Exec=/usr/bin/mikiosk', (stage / f'usr/share/applications/{APP}.desktop').read_text())
            self.assertIn('exec /usr/lib/mikiosk/mikiosk "$@"', (stage / 'usr/bin/mikiosk').read_text())
            self.assertFalse((install / 'share').exists())
            self.assertTrue((stage / 'usr/share/doc/mikiosk/copyright').is_file())

    def test_rejects_missing_assets_and_wrong_architecture(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            bundle = root / 'bundle'
            fixture(bundle)
            (bundle / 'mikiosk').write_bytes(fake_elf(machine=183))
            with self.assertRaisesRegex(ValueError, 'amd64'):
                prepare(bundle, root / 'stage')
            (bundle / 'data/icudtl.dat').unlink()
            with self.assertRaisesRegex(ValueError, 'Incomplete'):
                prepare(bundle, root / 'stage')

    @unittest.skipUnless(Path('/etc/debian_version').exists() and all(shutil.which(c) for c in
                         ('gcc', 'dpkg', 'dpkg-architecture', 'dpkg-shlibdeps', 'dpkg-deb')),
                         'Native Debian packaging tools required')
    def test_build_native_fixture(self):
        if subprocess.check_output(['dpkg', '--print-architecture'], text=True).strip() != 'amd64':
            self.skipTest('amd64 required')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            bundle = root / 'bundle'
            fixture(bundle)
            source = root / 'test.c'
            source.write_text('int fixture_value(void) { return 0; }\n', encoding='utf-8')
            for library in (bundle / 'lib').glob('*.so'):
                subprocess.run(['gcc', '-shared', '-fPIC', f'-Wl,-soname,{library.name}',
                                str(source), '-o', str(library)], check=True)
                self.assertEqual(elf_type(library), 3)
            source.write_text('extern int fixture_value(void);\nint main(void) { return fixture_value(); }\n',
                              encoding='utf-8')
            subprocess.run(['gcc', str(source), '-Wl,-rpath,$ORIGIN/lib',
                            f'-L{bundle / "lib"}', '-l:extra.so', '-o', str(bundle / 'mikiosk')], check=True)
            output = root / 'output'
            result = package(bundle, output, '1.0.0-1', 'Fixture <test@example.invalid>')
            self.assertEqual(subprocess.check_output(['dpkg-deb', '-f', str(result), 'Architecture'], text=True).strip(), 'amd64')
            self.assertIn('libc6', subprocess.check_output(['dpkg-deb', '-f', str(result), 'Depends'], text=True))
            extracted = root / 'extracted'
            subprocess.run(['dpkg-deb', '-x', str(result), str(extracted)], check=True)
            subprocess.run([str(extracted / 'usr/lib/mikiosk/mikiosk')], check=True)
            self.assertTrue((extracted / f'usr/share/applications/{APP}.desktop').is_file())
            with result.open('rb') as stream:
                digest = hashlib.file_digest(stream, 'sha256').hexdigest()
            self.assertEqual(result.with_suffix('.deb.sha256').read_text().split()[0], digest)
            with self.assertRaises(FileExistsError):
                package(bundle, output, '1.0.0-1', 'Fixture <test@example.invalid>')
