import tempfile
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET
import zipfile

from tool.package_msix import (
    FOUNDATION, UAP10, RESCAP, REQUIRED, RUNTIME, LOGOS,
    manifest, prepare, store_version, verify,
)


class StorePackagingTest(unittest.TestCase):
    def identity(self):
        return manifest('Example.Mikiosk', 'CN=Example', 'Example & Company', '1.0.0.0')

    def test_store_version_rules(self):
        self.assertEqual(store_version('1.2.65535.0'), '1.2.65535.0')
        for value in ('0.1.0.0', '1.0.0.1', '1.0.65536.0', '1.0.0', '01.0.0.0'):
            with self.subTest(value=value), self.assertRaises(ValueError):
                store_version(value)

    def test_manifest_exact_identity_and_minimal_capabilities(self):
        root = ET.fromstring(self.identity())
        identity = root.find(f'{{{FOUNDATION}}}Identity')
        self.assertEqual(identity.attrib['Name'], 'Example.Mikiosk')
        self.assertEqual(identity.attrib['Publisher'], 'CN=Example')
        self.assertEqual(identity.attrib['ProcessorArchitecture'], 'x64')
        app = root.find(f'.//{{{FOUNDATION}}}Application')
        self.assertEqual(app.attrib['Executable'], 'mikiosk.exe')
        self.assertEqual(app.attrib[f'{{{UAP10}}}TrustLevel'], 'mediumIL')
        self.assertEqual(root.find(f'.//{{{FOUNDATION}}}PublisherDisplayName').text, 'Example & Company')
        caps = root.find(f'{{{FOUNDATION}}}Capabilities')
        self.assertEqual([(c.tag, c.attrib['Name']) for c in caps],
                         [(f'{{{RESCAP}}}Capability', 'runFullTrust')])
        with self.assertRaises(ValueError):
            manifest('', '', '', '1.0.0.0')

    def test_staging_requires_runtime_and_keeps_bundle_assets(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            bundle, crt, stage = root / 'bundle', root / 'crt', root / 'stage'
            crt.mkdir()
            for name in REQUIRED:
                path = bundle / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(b'fixture')
            for name in RUNTIME:
                (crt / name).write_bytes(b'fixture')
            (bundle / 'mikiosk.pdb').touch()
            prepare(bundle, stage, crt, self.identity())
            self.assertTrue((stage / 'AppxManifest.xml').is_file())
            self.assertTrue((stage / 'Assets/StoreLogo.png').is_file())
            self.assertFalse((stage / 'mikiosk.pdb').exists())
            (crt / RUNTIME[0]).unlink()
            with self.assertRaises(ValueError):
                prepare(bundle, root / 'missing', crt, self.identity())

    def test_archive_requires_complete_payload_and_matching_identity(self):
        with tempfile.TemporaryDirectory() as work:
            path = Path(work) / 'fixture.msix'
            with zipfile.ZipFile(path, 'w') as archive:
                archive.writestr('AppxManifest.xml', self.identity())
            with self.assertRaises(ValueError):
                verify(path, self.identity())
            with zipfile.ZipFile(path, 'a') as archive:
                for name in (*REQUIRED, *RUNTIME, *(f'Assets/{x}' for x in LOGOS),
                             'AppxBlockMap.xml', '[Content_Types].xml'):
                    archive.writestr(name, b'fixture')
            verify(path, self.identity())
            stage = Path(work) / 'stage'
            stage.mkdir()
            (stage / 'missing-native.dll').write_bytes(b'fixture')
            with self.assertRaises(ValueError):
                verify(path, self.identity(), stage)
            with self.assertRaises(ValueError):
                verify(path, manifest('Example.Other', 'CN=Example', 'Example', '1.0.0.0'))


if __name__ == '__main__':
    unittest.main()
