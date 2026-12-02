#!/usr/bin/env python3
"""Package the locked Windows release with Windows SDK MakeAppx (Store upload).

No signing certificate or Partner Center API token is needed for this step.
The manifest uses the actual reserved product identity supplied by the publisher.
"""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parent.parent
FOUNDATION = 'http://schemas.microsoft.com/appx/manifest/foundation/windows10'
UAP = 'http://schemas.microsoft.com/appx/manifest/uap/windows10'
UAP10 = UAP + '/10'
RESCAP = 'http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities'
for prefix, namespace in [('', FOUNDATION), ('uap', UAP), ('uap10', UAP10), ('rescap', RESCAP)]:
    ET.register_namespace(prefix, namespace)

REQUIRED = (
    'mikiosk.exe', 'flutter_windows.dll', 'data/app.so', 'data/icudtl.dat',
    'data/flutter_assets/AssetManifest.bin',
    'data/flutter_assets/assets/audio/pos-add.wav',
    'data/flutter_assets/assets/branding/mikiosk-symbol.png',
    'data/flutter_assets/assets/fonts/pdf/NotoSans-Regular.ttf',
)
LOGOS = ('StoreLogo.png', 'Square44x44Logo.png', 'Square150x150Logo.png')
RUNTIME = ('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')


def store_version(value):
    if not re.fullmatch(r'(?:0|[1-9]\d{0,4})(?:\.(?:0|[1-9]\d{0,4})){3}', value):
        raise ValueError('Store version must have four canonical integer components')
    parts = [int(part) for part in value.split('.')]
    if not parts[0] or parts[3] != 0 or max(parts) > 65535:
        raise ValueError('Store version requires nonzero major, components <=65535 and revision 0')
    return value


def manifest(name, publisher, display, version):
    if not re.fullmatch(r'[A-Za-z0-9.-]{3,50}', name):
        raise ValueError('Set STORE_IDENTITY_NAME to the exact Partner Center identity name')
    if not publisher.strip().upper().startswith('CN=') or '2.25.311729368913984317654407730594956997722' in publisher:
        raise ValueError('Set STORE_PUBLISHER to the Partner Center Publisher, without unsigned marker')
    if not display.strip() or len(display) > 256:
        raise ValueError('Set STORE_PUBLISHER_DISPLAY_NAME to the Partner Center display name')
    version = store_version(version)
    package = ET.Element(f'{{{FOUNDATION}}}Package', {'IgnorableNamespaces': 'uap uap10 rescap'})

    def add(parent, tag, attrs=None, value=None, namespace=FOUNDATION):
        item = ET.SubElement(parent, f'{{{namespace}}}{tag}', attrs or {})
        item.text = value
        return item

    add(package, 'Identity', {'Name': name, 'Publisher': publisher,
                              'Version': version, 'ProcessorArchitecture': 'x64'})
    props = add(package, 'Properties')
    add(props, 'DisplayName', value='Mikiosk - POS')
    add(props, 'PublisherDisplayName', value=display)
    add(props, 'Logo', value=r'Assets\StoreLogo.png')
    deps = add(package, 'Dependencies')
    add(deps, 'TargetDeviceFamily', {'Name': 'Windows.Desktop',
                                    'MinVersion': '10.0.19041.0',
                                    'MaxVersionTested': '10.0.26100.0'})
    resources = add(package, 'Resources')
    for language in ('en-us', 'es', 'pt'):
        add(resources, 'Resource', {'Language': language})
    apps = add(package, 'Applications')
    app = add(apps, 'Application', {
        'Id': 'Mikiosk', 'Executable': 'mikiosk.exe',
        f'{{{UAP10}}}RuntimeBehavior': 'packagedClassicApp',
        f'{{{UAP10}}}TrustLevel': 'mediumIL',
    })
    add(app, 'VisualElements', {'DisplayName': 'Mikiosk',
                                'Description': 'Offline point of sale and retail management',
                                'BackgroundColor': 'transparent',
                                'Square150x150Logo': r'Assets\Square150x150Logo.png',
                                'Square44x44Logo': r'Assets\Square44x44Logo.png'}, namespace=UAP)
    caps = add(package, 'Capabilities')
    add(caps, 'Capability', {'Name': 'runFullTrust'}, namespace=RESCAP)
    ET.indent(package)
    return ET.tostring(package, encoding='utf-8', xml_declaration=True)


def require_files(directory, names):
    missing = [name for name in names if not (directory / name).is_file()]
    if missing:
        raise ValueError(f'Missing package files: {missing}')


def prepare(bundle, stage, crt, identity):
    require_files(bundle, REQUIRED)
    require_files(crt, RUNTIME)
    logos = ROOT / 'windows' / 'packaging' / 'Assets'
    require_files(logos, LOGOS)
    shutil.copytree(bundle, stage, ignore=shutil.ignore_patterns('*.pdb', '*.ilk', '*.exp', '*.lib'))
    # VC++ app-local redistribution from the licensed Visual Studio redist directory.
    for dll in crt.glob('*.dll'):
        shutil.copy2(dll, stage / dll.name)
    shutil.copytree(logos, stage / 'Assets')
    (stage / 'AppxManifest.xml').write_bytes(identity)
    shutil.copy2(ROOT / 'LICENSE', stage / 'LICENSE.txt')


def verify(package, expected_manifest, stage=None):
    with zipfile.ZipFile(package) as archive:
        names = {name.replace('\\', '/').lower() for name in archive.namelist()}
        required = (*REQUIRED, *RUNTIME, *(f'Assets/{name}' for name in LOGOS),
                    'AppxManifest.xml', 'AppxBlockMap.xml', '[Content_Types].xml')
        missing = [name for name in required if name.lower() not in names]
        if missing:
            raise ValueError(f'Invalid MSIX: missing {missing}')
        if stage is not None:
            missing_payload = [file.relative_to(stage).as_posix() for file in stage.rglob('*')
                               if file.is_file() and file.relative_to(stage).as_posix().lower() not in names]
            if missing_payload:
                raise ValueError(f'Incomplete packaged release: {missing_payload}')
        bad = archive.testzip()
        if bad is not None:
            raise ValueError(f'Invalid MSIX: corrupt member {bad}')
        actual = ET.fromstring(archive.read('AppxManifest.xml'))
        expected = ET.fromstring(expected_manifest)
        tag = f'{{{FOUNDATION}}}Identity'
        if actual.find(tag).attrib != expected.find(tag).attrib:
            raise ValueError('Package identity differs from requested identity')
        if 'appxsignature.p7x' in names:
            raise ValueError('Expected unsigned Store submission package')


def locate_tools():
    program_files = Path(os.environ['ProgramFiles(x86)'])
    sdk = program_files / 'Windows Kits' / '10' / 'bin'
    candidates = list(sdk.glob('10.*/x64/makeappx.exe'))
    if not candidates:
        raise RuntimeError('Windows SDK MakeAppx.exe not found')
    makeappx = max(candidates, key=lambda p: tuple(map(int, p.parents[1].name.split('.'))))
    vswhere = program_files / 'Microsoft Visual Studio' / 'Installer' / 'vswhere.exe'
    vs = subprocess.check_output([str(vswhere), '-latest', '-products', '*', '-requires',
                                  'Microsoft.VisualStudio.Component.VC.Tools.x86.x64',
                                  '-property', 'installationPath'], text=True).strip()
    if not vs:
        raise RuntimeError('Visual C++ toolchain not found')
    redist = Path(vs) / 'VC' / 'Redist' / 'MSVC'
    choices = [p for p in redist.glob('*/x64/Microsoft.VC*.CRT')
               if all((p / dll).is_file() for dll in RUNTIME)]
    if not choices:
        raise RuntimeError('Visual C++ redistributable directory not found')
    crt = max(choices, key=lambda p: tuple(map(int, p.parents[1].name.split('.'))))
    return makeappx, crt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--version', required=True, type=store_version)
    parser.add_argument('--bundle', type=Path, default=ROOT / 'build/windows/x64/runner/Release')
    parser.add_argument('--output', type=Path, default=ROOT / 'build/store')
    args = parser.parse_args()
    identity = manifest(os.environ.get('STORE_IDENTITY_NAME', ''),
                        os.environ.get('STORE_PUBLISHER', ''),
                        os.environ.get('STORE_PUBLISHER_DISPLAY_NAME', ''), args.version)
    makeappx, crt = locate_tools()
    args.output.mkdir(parents=True, exist_ok=True)
    package = args.output / f'Mikiosk-{args.version}-x64.msix'
    checksum = package.with_suffix('.msix.sha256')
    if package.exists() or checksum.exists():
        raise FileExistsError('Refusing to overwrite an existing package')
    # Build in an isolated temporary directory. Only verified output is published.
    with tempfile.TemporaryDirectory(dir=args.output) as work:
        stage = Path(work) / 'stage'
        temporary = Path(work) / 'Mikiosk.msix'
        prepare(args.bundle, stage, crt, identity)
        subprocess.run([str(makeappx), 'pack', '/d', str(stage), '/p', str(temporary)], check=True)
        verify(temporary, identity, stage)
        with temporary.open('rb') as handle:
            hasher = hashlib.sha256()
            for block in iter(lambda: handle.read(1024 * 1024), b''):
                hasher.update(block)
            digest = hasher.hexdigest()
        temporary.rename(package)
        checksum.write_text(f'{digest}  {package.name}\n', encoding='ascii')
    print(f'Validated Store submission package: {package}')


if __name__ == '__main__':
    main()
