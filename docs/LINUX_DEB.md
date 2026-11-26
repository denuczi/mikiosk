# Linux Debian package (amd64)

Build from the same reviewed source commit as the Windows Store submission, using
Flutter 3.50.0 and the committed lockfile. Use a clean Debian amd64 build system
that matches the oldest distribution you intend to support. A package built on a
newer distro may require newer glibc and GTK libraries. This is a third-party
binary package for local distribution, not a Debian archive submission.

## Build

Install the native build tools (see Quality workflow) plus Python 3.11 or newer
and `dpkg-dev`. Run the full QA suite before packaging. From the repository root:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
python3 tool/configure_analyzer.py
flutter analyze --no-pub
flutter test --no-pub
flutter build linux --release --no-pub
python3 tool/package_deb.py --maintainer 'Your real name <your real email>'
```

Use your actual maintainer name and email; they appear in the package metadata.
The package version is derived from the stable `pubspec.yaml` version:
`1.0.0+1` becomes `1.0.0-1`. The script refuses to overwrite an existing package.
Outputs: `build/deb/mikiosk_1.0.0-1_amd64.deb` and its `.sha256` checksum (for
that example version). No root privileges are required for packaging.

The script verifies required resources and amd64 ELF headers, copies the release
runtime and native assets into `/usr/lib/mikiosk`, installs an executable wrapper
in `/usr/bin/mikiosk`, and installs the desktop entry and icons into `/usr/share`.
It uses `dpkg-shlibdeps` to derive system dependencies from all bundled ELF
executables and shared libraries. Unresolved dependencies fail the build; no
ignore-missing-info flag is used. `libcanberra-pulse` is recommended for audio.
Dynamically loaded system libraries and optional peripheral behavior still need
clean-system tests. No application data, signing keys or database are included.

## Verify and install on a test system

```sh
cd build/deb
sha256sum -c mikiosk_1.0.0-1_amd64.deb.sha256
dpkg-deb -I mikiosk_1.0.0-1_amd64.deb
dpkg-deb -c mikiosk_1.0.0-1_amd64.deb
sudo apt install ./mikiosk_1.0.0-1_amd64.deb
```

Use an isolated OS user/VM with a test store and an external verified backup.
Launch from the application menu or `mikiosk` (as an ordinary user), verify
localization, sales, recovery, peripherals, PDF/Excel, backup/restore, and an
upgrade from a prior package. The package does not contain maintainer scripts
that remove user data. Never assume data compatibility with other distribution
channels; test the actual storage location and upgrade. Remove the test package
with `sudo apt remove mikiosk` if necessary. Do not use destructive resets on a
real store. Any older manually registered desktop launcher in the user's home may
shadow the installed launcher; review that shortcut independently.

Keep the source commit, build distro/SDK, package version and checksum with the
release records. A successful package build is not a performance certification
or evidence of operation on other Debian/Ubuntu versions. Complete 20F.5 and
Windows Store gates before declaring general production readiness.
