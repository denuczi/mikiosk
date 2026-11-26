# Windows Store distribution

This project can produce a Windows x64 Store submission package without a local Windows machine. The `Windows Store MSIX` GitHub Actions workflow uses the same locked Flutter SDK and dependencies as Quality, then Windows SDK `MakeAppx.exe`. It does not publish a submission, create a developer account, sign a direct-download installer, or claim Store certification.

## Publisher setup (required once)

1. In [Partner Center](https://partner.microsoft.com/dashboard), reserve the app name and open the product identity page. Copy the actual Package/Identity/Name, Package/Identity/Publisher and PublisherDisplayName values. Do not use `io.github.denuczi.mikiosk` or a made-up certificate subject unless Partner Center explicitly assigns that exact value.
2. In the repository, open Settings → Secrets and variables → Actions → Variables. Set these **repository variables** (not signing secrets):
   - `STORE_IDENTITY_NAME`: exact package identity name.
   - `STORE_PUBLISHER`: exact Publisher DN (normally `CN=...`).
   - `STORE_PUBLISHER_DISPLAY_NAME`: exact publisher display name.
3. Keep these values stable for updates. Complete the public Store listing, developer contact, age ratings, privacy disclosures, screenshots, and markets. Review and publish `PRIVACY_POLICY.md` at an accessible HTTPS URL, then enter that URL in Partner Center. The app has an offline privacy notice under About. Do not claim fiscal certification, encryption, or compatibility with untested peripherals.

## Build from GitHub Actions

Commit the code and format it with the pinned SDK; push the reviewed changes to the repository's default branch. In Actions → Windows Store MSIX → Run workflow, select the reviewed branch and a strictly increasing Store package version. For the first stable application version `1.0.0+1`, the corresponding initial Store candidate is `1.0.0.0`, provided no equal or higher package has already been submitted for this architecture. The Store package version is independently supplied to the workflow. The first component must be nonzero, all components must be in 0..65535, and the final component must be zero. Record the association between each published package version and its source commit/app version. An existing submission may require a higher version.

The job validates configuration, resolves the lockfile, generates Drift and localizations, runs all static checks and Flutter tests, and builds a release on `windows-2025`. It stages the entire release (excluding debug/linker artifacts), the app-local Visual C++ redistributable DLLs from the installed toolchain's licensed redist directory, official Mikiosk tile assets and the application license. It uses MakeAppx with normal schema validation, verifies the staged payload and ZIP CRCs, checks the exact identity and creates a SHA-256 checksum. The artifact is retained for 30 days. No repository write permission, Store token or private signing key is used.

From a Linux terminal with authenticated `gh`:

```sh
gh workflow run windows-store.yml --ref main -f store_version=1.0.0.0
gh run list --workflow windows-store.yml --limit 5
gh run watch RUN_ID --exit-status
gh run download RUN_ID --name Mikiosk-Store-x64-1.0.0.0 --dir "$HOME/Downloads/mikiosk-store"
```

Replace `RUN_ID` with the actual successful workflow run ID. Downloaded artifacts include `Mikiosk-1.0.0.0-x64.msix` and `Mikiosk-1.0.0.0-x64.msix.sha256`. Verify with `sha256sum -c` in the downloaded directory. Upload the `.msix` file, not the GitHub artifact ZIP, to the Packages page of the Partner Center submission.

## Package decisions

- Target: Windows Desktop x64, manifest minimum 10.0.19041.0 (Windows 10 2004 and newer, including Windows 11). This is a package floor, not a tested compatibility statement or a promise of OS vendor support. `MaxVersionTested` targets SDK 26100; it is not evidence that this repository has passed a Windows 11 retail test.
- Runtime behavior: packaged classic Win32 app at medium integrity, with `runFullTrust` because the Flutter runner, file dialogs, SQLite and native printing use desktop APIs. No administrator elevation or additional capabilities are requested. Explain this restricted capability during Store submission if prompted.
- The package is unsigned for Store upload; the Store signs accepted packages. This is not a sideloadable production installer. Do not add the unsigned-install OID to the Partner Center publisher. Direct installation outside the Store requires its own trusted signing and testing strategy.
- Store-managed updates; stable identity is essential to retain the application data location. Application data is stored in the platform application-support directory, never in the installation folder. Test updates of packaged builds and restoration from external backups before release. Standalone/unpackaged storage and Store package storage may differ; do not promise automatic migration between them.
- English, Spanish and Portuguese resources are declared. The app includes its own localized UI; configure all three Store descriptions separately if desired.

## Release gates (not satisfied by building alone)

- Confirm Quality and Windows Store MSIX are green at the intended commit.
- Run Windows App Certification Kit where supported and submit the exact identity to Partner Center for package validation. GitHub's Windows Server runner does not replace a Windows 10/11 desktop installation test.
- On Windows 10/11 x64, test Store installation/launch, updating without losing a real test store, restart with open cash and pending checkout, barcode/keyboard, audio, file selectors, PDFs/printing, XLSX, backup/restore and factory reset. Use only test data for destructive cases. An external test machine, Windows VM or Store private testing can provide this evidence.
- Verify privacy policy URL and listing, and complete the certification process. No app is published by this workflow.

Official references:
- https://docs.flutter.dev/platform-integration/windows/building
- https://learn.microsoft.com/windows/msix/desktop/desktop-to-uwp-manual-conversion
- https://learn.microsoft.com/windows/apps/publish/publish-your-app/msix/app-package-requirements
- https://learn.microsoft.com/windows/apps/publish/publish-your-app/device-families
- https://learn.microsoft.com/windows/msix/package/sign-msix-package-guide
- https://learn.microsoft.com/windows/apps/publish/store-readiness-checklist
