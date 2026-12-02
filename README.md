<div align="center">

<img src="assets/branding/mikiosk-symbol.png" alt="Mikiosk logo" width="112" height="112">

# Mikiosk

**Point of sale and stock control that lives on your computer.**<br>
Built for kiosks, corner shops, and small retailers. No account, no subscription, no internet required.

<br>

<a href="https://apps.microsoft.com/detail/9NGXDFTDT61Z"><img src="https://img.shields.io/badge/Microsoft%20Store-Get%20it%20for%20Windows-0078D4?style=for-the-badge" alt="Get Mikiosk from the Microsoft Store"></a>

<br>

<img src="https://img.shields.io/github/v/tag/denuczi/mikiosk?label=version&style=flat-square" alt="Version">
<img src="https://img.shields.io/github/license/denuczi/mikiosk?style=flat-square" alt="MIT license">
<img src="https://img.shields.io/badge/platform-Windows%20%7C%20Linux-444?style=flat-square" alt="Windows and Linux">
<img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50">
<a href="https://github.com/denuczi/mikiosk/actions/workflows/quality.yml"><img src="https://github.com/denuczi/mikiosk/actions/workflows/quality.yml/badge.svg" alt="Quality workflow"></a>

<br>

[Install](#install) &nbsp;|&nbsp; [Features](#features) &nbsp;|&nbsp; [Privacy](#privacy) &nbsp;|&nbsp; [Build from source](#build-from-source) &nbsp;|&nbsp; [Documentation](#documentation)

</div>

<br>

<div align="center">

<img src="preview/1-point-of-sale.png" alt="Mikiosk point of sale screen" width="860">

</div>

<br>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="preview/2-products.png" alt="Product catalog"><br>
      <sub>Product catalog</sub>
    </td>
    <td align="center" width="50%">
      <img src="preview/5-inventory-light-mode.png" alt="Inventory in light mode"><br>
      <sub>Inventory, light theme</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="preview/3-products-labels.png" alt="Barcode label designer"><br>
      <sub>Barcode labels</sub>
    </td>
    <td align="center" width="50%">
      <img src="preview/4-products-labels-pdf-preview.png" alt="Barcode labels PDF preview"><br>
      <sub>Label PDF preview</sub>
    </td>
  </tr>
</table>

<br>

## What is Mikiosk

Mikiosk is a desktop point of sale for the counter of a small shop. You sell, control stock, close the cash register, record expenses, and read your reports, all from one fast application that stores its data in a local SQLite database on your own machine.

Local operation is meant to stay free and independent of any account or internet connection. Your shop keeps working when the connection drops, because it never depended on one.

- **Local first.** Your sales, stock, customers, and cash records stay on your device. Nothing is uploaded.
- **Exact money.** Amounts are handled as exact minor units with checked arithmetic, never as floating point numbers.
- **Made for the counter.** Sell by piece, weight, or volume, park a cart while another customer is served, and recover an interrupted checkout after a power cut.
- **Honest scope.** Receipts are non-fiscal and payments are recorded, not processed. Mikiosk does not claim features it does not have.

## Install

**Current version: 1.0.0**

### Windows (Microsoft Store)

Mikiosk is published on the Microsoft Store. Updates are delivered by the Store automatically.

| | |
|---|---|
| **Store page** | [apps.microsoft.com/detail/9NGXDFTDT61Z](https://apps.microsoft.com/detail/9NGXDFTDT61Z) |
| **Product ID** | `9NGXDFTDT61Z` |
| **Requires** | Windows 10 version 2004 (build 19041) or newer, 64-bit (x64) |

Prefer the command line? With Windows Package Manager:

```powershell
winget install --id 9NGXDFTDT61Z --source msstore
```

### Linux (.deb package)

A Debian package for 64-bit (amd64) systems is attached to each [release](https://github.com/denuczi/mikiosk/releases). It works on Debian and Debian-based distributions such as Ubuntu.

```bash
# 1. Download the package and its checksum
wget https://github.com/denuczi/mikiosk/releases/download/v1.0.0/mikiosk_1.0.0-1_amd64.deb
wget https://github.com/denuczi/mikiosk/releases/download/v1.0.0/mikiosk_1.0.0-1_amd64.deb.sha256

# 2. Verify the download
sha256sum -c mikiosk_1.0.0-1_amd64.deb.sha256

# 3. Install (apt resolves the dependencies for you)
sudo apt install ./mikiosk_1.0.0-1_amd64.deb
```

Open **Mikiosk** from your application menu, or run `mikiosk` in a terminal as a regular user. For the cash register sound, `libcanberra-pulse` is recommended and is installed by default with recommended packages.

To upgrade, install the newer `.deb` the same way. To remove the application:

```bash
sudo apt remove mikiosk
```

Removing the package does not delete your store data. Create a backup from inside the app before upgrading or uninstalling, and keep a copy outside the computer.

> The package is built on a recent distribution, so very old releases may lack the required system libraries. You can build the package yourself on the oldest system you want to support, as described in [Linux Debian distribution](docs/LINUX_DEB.md).

## Features

**Selling**
- Draft cart with exact piece, weight, and volume quantities
- Parked drafts, automatically saved while you work
- Line repricing, discounts, coupons, and non-fiscal tax estimates
- Cash and externally received payments, split settlement, and exact change
- Recovery of interrupted checkouts
- Returns and cancellations with exact partial quantities, original tender refunds, and optional stock recovery

**Catalog and stock**
- Products and categories, with stock deducted atomically on every sale
- Inventory ledger with opening balances, receipts, adjustments, and per-product history
- Bulk price updates by percentage or amount, and product import
- Barcode label printing for EAN-8, EAN-13, UPC-A, and Code 128, on sheets or label rolls
- Suppliers and received purchases that update stock and acquisition cost

**Cash, customers, and expenses**
- Cash register sessions with opening cash, manual movements, and closing reconciliation
- Customer records and account balances
- Business expenses with custom categories and payment methods, linked to the cash drawer when paid in cash

**Reports and documents**
- Reports for net sales, revenue, gross profit, expenses, payment methods, cash reconciliation, inventory value, and receivables, with local charts
- PDF export from products, customers, sales, expenses, cash sessions, and reports
- XLSX export for spreadsheet work
- Non-fiscal receipts for 58 mm and 80 mm thermal printers, custom rolls, A4, and Letter, with an optional sale QR code

**Your shop, your way**
- 51 selectable currencies, with an explicit and audited base-currency conversion
- English, Spanish, and Portuguese interface
- Light and dark themes
- Local backup, restore, and factory reset

### What Mikiosk does not do

Mikiosk does not issue fiscal invoices, does not process card or online payments, and does not sync to the cloud. Any payment received outside the application is recorded by you as an entry in the sales history. Do not present its receipts as tax documents.

## Privacy

Mikiosk keeps its data on your device, requires no account, and does not send your information to the developer or to third parties. Read the full [Privacy Policy](https://denuczi.github.io/mikiosk/privacy.html).

Backups and exported files are not encrypted by the application. Use a device password and disk encryption such as BitLocker on Windows to protect them.

## Build from source

You need the pinned Flutter SDK (**3.50.0**, set in `.fvmrc`) with **Dart 3.14.0 or later**.

```bash
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
python3 tool/configure_analyzer.py
flutter run -d linux
```

On Windows, use `flutter run -d windows` with Visual Studio's Desktop development with C++ workload. Linux builds also need Clang, CMake, Ninja, pkg-config, and the GTK 3 development headers. The exact package names are listed in the [quality workflow](.github/workflows/quality.yml).

Run the checks before sending changes:

```bash
dart format --output=none --set-exit-if-changed lib test
python3 tool/check_import_boundaries.py
python3 tool/check_localizations.py
python3 tool/check_neutral_spanish.py
python3 tool/check_sdk_compatibility.py
flutter analyze --no-pub
flutter test --no-pub
```

Do not run `flutter create` as a setup step, because the platform runners are already tracked. The Drift output `lib/core/data/app_database.g.dart` is tracked and must be regenerated whenever its inputs change.

## Documentation

| Topic | Guide |
|---|---|
| Architecture and implemented behavior | [AI_HANDOFF.md](docs/AI_HANDOFF.md) |
| Release audit and gates | [RELEASE_READINESS.md](docs/RELEASE_READINESS.md) |
| Windows Store packaging | [WINDOWS_STORE.md](docs/WINDOWS_STORE.md) |
| Linux Debian packaging | [LINUX_DEB.md](docs/LINUX_DEB.md) |
| Backup, restore, and factory reset | [BACKUP_RESTORE.md](docs/BACKUP_RESTORE.md) |
| PDF and XLSX export | [PDF_EXPORT.md](docs/PDF_EXPORT.md), [XLSX_EXPORT.md](docs/XLSX_EXPORT.md) |
| Receipts and barcode labels | [THERMAL_RECEIPTS.md](docs/THERMAL_RECEIPTS.md), [BARCODE_LABELS.md](docs/BARCODE_LABELS.md) |
| Bulk catalog operations | [BULK_CATALOG.md](docs/BULK_CATALOG.md) |
| Suppliers and purchases | [PURCHASES.md](docs/PURCHASES.md) |

## Support

Found a bug or have an idea? [Open an issue](https://github.com/denuczi/mikiosk/issues). When reporting a problem, include your operating system, the Mikiosk version shown in About, and the steps to reproduce it. Please never attach real customer data or a real store backup.

## License

Mikiosk is released under the [MIT License](LICENSE). The bundled Noto Sans fonts are distributed under the SIL Open Font License.
