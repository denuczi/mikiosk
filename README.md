<div align="center">

<img src="assets/branding/mikiosk-symbol.png" alt="Mikiosk logo" width="104" height="104">

<h1>Mikiosk</h1>

<p><strong>Point of sale and stock control, right on your computer.</strong><br>
Built for kiosks, corner shops, and small retailers. No account, no subscription, and no internet connection required for everyday operations.</p>

<p>
  <a href="https://apps.microsoft.com/detail/9NGXDFTDT61Z">
    <img src="https://img.shields.io/badge/Download-Windows%20%7C%20Microsoft%20Store-0078D4?style=for-the-badge&logo=microsoftstore&logoColor=white" alt="Download Mikiosk for Windows from Microsoft Store">
  </a>
  <a href="https://github.com/denuczi/mikiosk/releases/latest">
    <img src="https://img.shields.io/badge/Download-Linux%20%7C%20Debian-333333?style=for-the-badge&logo=linux&logoColor=white" alt="Download Mikiosk for Linux">
  </a>
</p>

<p>
  <img src="https://img.shields.io/github/v/tag/denuczi/mikiosk?label=version&style=flat-square" alt="Latest version">
  <img src="https://img.shields.io/github/license/denuczi/mikiosk?style=flat-square" alt="MIT license">
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Linux-444?style=flat-square" alt="Windows and Linux">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50">
  <a href="https://github.com/denuczi/mikiosk/actions/workflows/quality.yml">
    <img src="https://github.com/denuczi/mikiosk/actions/workflows/quality.yml/badge.svg" alt="Quality workflow">
  </a>
</p>

<p>
  <a href="#overview">Overview</a> &nbsp;·&nbsp;
  <a href="#screenshots">Screenshots</a> &nbsp;·&nbsp;
  <a href="#download">Download</a> &nbsp;·&nbsp;
  <a href="#features">Features</a> &nbsp;·&nbsp;
  <a href="#privacy">Privacy</a> &nbsp;·&nbsp;
  <a href="#build-from-source">Build from source</a> &nbsp;·&nbsp;
  <a href="#documentation">Documentation</a>
</p>

</div>

---

<p align="center">
  <img src="preview/6-Mikiosk-POS-in-action.png" alt="Mikiosk point of sale in use at a retail counter" width="920">
</p>
<p align="center"><sub>A point-of-sale workflow designed for the pace of everyday retail.</sub></p>

## Overview

Mikiosk is a desktop point-of-sale and retail management application for kiosks, corner shops, and small businesses. It brings sales, inventory, cash management, customer records, expenses, and reports together in one application.

The application stores business data in a local SQLite database on the computer where it runs. It does not require an online account, a subscription, or a cloud service. Daily sales and stock operations continue to work without an internet connection.

<table align="center" width="100%">
  <tr>
    <td align="center" width="25%" valign="top">
      <strong>Local-first</strong><br>
      <sub>Business data stays on your device. No cloud account or remote database is required.</sub>
    </td>
    <td align="center" width="25%" valign="top">
      <strong>Offline operation</strong><br>
      <sub>Sell, manage stock, print documents, and review reports without an internet connection.</sub>
    </td>
    <td align="center" width="25%" valign="top">
      <strong>Exact amounts</strong><br>
      <sub>Money is stored in integer minor units and processed with checked arithmetic.</sub>
    </td>
    <td align="center" width="25%" valign="top">
      <strong>Clear scope</strong><br>
      <sub>Receipts are non-fiscal. Payments are recorded, not processed.</sub>
    </td>
  </tr>
</table>

## Screenshots

<p align="center"><strong>Point of sale</strong></p>
<p align="center">
  <img src="preview/1-point-of-sale.png" alt="Mikiosk point-of-sale screen with product catalog and cart" width="860">
</p>

<table align="center" width="100%">
  <tr>
    <td align="center" width="50%" valign="top">
      <img src="preview/2-products.png" alt="Mikiosk product catalog" width="440"><br>
      <sub>Product catalog</sub>
    </td>
    <td align="center" width="50%" valign="top">
      <img src="preview/5-inventory-light-mode.png" alt="Mikiosk inventory in light theme" width="440"><br>
      <sub>Inventory · Light theme</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%" valign="top">
      <img src="preview/3-products-labels.png" alt="Mikiosk barcode label designer" width="440"><br>
      <sub>Barcode label designer</sub>
    </td>
    <td align="center" width="50%" valign="top">
      <img src="preview/4-products-labels-pdf-preview.png" alt="Mikiosk printable barcode labels in PDF preview" width="440"><br>
      <sub>Printable label preview</sub>
    </td>
  </tr>
</table>

## Download

<div align="center">

<table width="100%">
  <tr>
    <td align="center" width="50%" valign="top">
      <h3>Windows</h3>
      <p>Install Mikiosk through Microsoft Store. Store-managed installation and updates.</p>
      <p>
        <a href="https://apps.microsoft.com/detail/9NGXDFTDT61Z">
          <img src="https://img.shields.io/badge/Download%20for-Windows-0078D4?style=for-the-badge&logo=microsoftstore&logoColor=white" alt="Download for Windows">
        </a>
      </p>
      <sub>Windows 10 version 2004 (build 19041) or newer · 64-bit (x64)</sub>
    </td>
    <td align="center" width="50%" valign="top">
      <h3>Linux</h3>
      <p>Download the Debian package for 64-bit systems from GitHub Releases.</p>
      <p>
        <a href="https://github.com/denuczi/mikiosk/releases/latest">
          <img src="https://img.shields.io/badge/Download%20for-Linux-333333?style=for-the-badge&logo=linux&logoColor=white" alt="Download for Linux">
        </a>
      </p>
      <sub>Debian 13 (Trixie), Ubuntu 24.04, or compatible newer amd64 distributions</sub>
    </td>
  </tr>
</table>

</div>

### Windows installation

Open the Microsoft Store listing to install Mikiosk. The Store manages application installation and updates.

For command-line installation, use Windows Package Manager:

```powershell
winget install --id 9NGXDFTDT61Z --source msstore
```

### Linux installation

Download the `.deb` package and its checksum from the [latest release](https://github.com/denuczi/mikiosk/releases/latest). Open a terminal in the download directory and run:

```bash
# Verify the downloaded package
sha256sum -c mikiosk_1.0.0-1_amd64.deb.sha256

# Install the package and its dependencies
sudo apt install ./mikiosk_1.0.0-1_amd64.deb
```

Open **Mikiosk** from the application menu, or run `mikiosk` in a terminal as a regular user. The `libcanberra-pulse` package is recommended for point-of-sale sounds and is installed by default when recommended packages are included.

To upgrade, install the newer `.deb` package in the same way. To remove the application:

```bash
sudo apt remove mikiosk
```

Removing the package does not delete your store data. Create a backup from inside the app before upgrading or uninstalling, and keep a copy outside the computer.

> The published Debian package targets Debian 13 (Trixie), Ubuntu 24.04, and compatible newer amd64 distributions. Older distributions may not provide the required system libraries. To build for another Linux environment, follow the [Linux Debian packaging guide](docs/LINUX_DEB.md).

## Features

<table width="100%">
  <tr>
    <td width="50%" valign="top">
      <h3 align="center">Sales and checkout</h3>
      <ul>
        <li>Draft carts with exact piece, weight, and volume quantities.</li>
        <li>Parked carts, automatically saved while you work.</li>
        <li>Line repricing, discounts, coupons, and non-fiscal tax estimates.</li>
        <li>Cash and externally received payments, split settlement, and exact change.</li>
        <li>Recovery of interrupted checkouts.</li>
        <li>Returns and cancellations with exact partial quantities, original-tender refunds, and optional stock recovery.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3 align="center">Catalog and inventory</h3>
      <ul>
        <li>Products and categories, with stock deducted atomically on every sale.</li>
        <li>Inventory ledger with opening balances, receipts, adjustments, and per-product history.</li>
        <li>Bulk price updates by percentage or amount, and product import.</li>
        <li>Barcode label printing for EAN-8, EAN-13, UPC-A, and Code 128, on sheets or label rolls.</li>
        <li>Suppliers and received purchases that update stock and acquisition cost.</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3 align="center">Cash, customers, and expenses</h3>
      <ul>
        <li>Cash register sessions with opening cash, manual movements, and closing reconciliation.</li>
        <li>Customer records and account balances.</li>
        <li>Business expenses with custom categories and payment methods, linked to the cash drawer when paid in cash.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3 align="center">Reports and documents</h3>
      <ul>
        <li>Reports for net sales, revenue, gross profit, expenses, payment methods, cash reconciliation, inventory value, and receivables, with local charts.</li>
        <li>PDF export from products, customers, sales, expenses, cash sessions, and reports.</li>
        <li>XLSX export for spreadsheet work.</li>
        <li>Non-fiscal receipts for 58 mm and 80 mm thermal printers, custom rolls, A4, and Letter, with an optional sale QR code.</li>
      </ul>
    </td>
  </tr>
</table>

### Store settings and customization

- 51 selectable currencies, with an explicit and audited base-currency conversion.
- English, Spanish, and Portuguese interface.
- Light and dark themes.
- Local backup, restore, and factory reset.

### What Mikiosk does not do

Mikiosk does not issue fiscal invoices, process card or online payments, or synchronize data to the cloud. Payments received outside the application are recorded as entries in the sales history. Mikiosk receipts are not tax documents.

## Privacy

Mikiosk stores business data in a local database on your device. It does not require an account and does not send your information to the developer or third parties. Read the [Privacy Policy](https://denuczi.github.io/mikiosk/privacy.html) for details about data handling, backups, and user responsibilities.

Backups and exported files are not encrypted by the application. Protect them with an account password and full-disk encryption, such as BitLocker on Windows.

## Build from source

Mikiosk uses Flutter **3.50.0** (pinned in `.fvmrc`) and Dart **3.14.0 or later**.

Install the project dependencies and generate the required files:

```bash
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
python3 tool/configure_analyzer.py
```

To run the Linux desktop application:

```bash
flutter run -d linux
```

On Windows, use `flutter run -d windows` with Visual Studio's **Desktop development with C++** workload. Linux desktop builds require Clang, CMake, Ninja, pkg-config, and the GTK 3 development headers. The exact CI dependencies are listed in the [quality workflow](.github/workflows/quality.yml).

Run the project checks before submitting changes:

```bash
dart format --output=none --set-exit-if-changed lib test
python3 tool/check_import_boundaries.py
python3 tool/check_localizations.py
python3 tool/check_neutral_spanish.py
python3 tool/check_sdk_compatibility.py
python3 -m unittest discover -s tool/tests -v
flutter analyze --no-pub
flutter test --no-pub
```

Do not run `flutter create` as a setup step: the platform runners are already tracked. The Drift output `lib/core/data/app_database.g.dart` is tracked and must be regenerated whenever its inputs change.

## Documentation

<table width="100%">
  <tr>
    <th align="left" width="34%">Topic</th>
    <th align="left">Guide</th>
  </tr>
  <tr><td>Architecture and implemented behavior</td><td><a href="docs/AI_HANDOFF.md">AI_HANDOFF.md</a></td></tr>
  <tr><td>Release audit and gates</td><td><a href="docs/RELEASE_READINESS.md">RELEASE_READINESS.md</a></td></tr>
  <tr><td>Windows Store packaging</td><td><a href="docs/WINDOWS_STORE.md">WINDOWS_STORE.md</a></td></tr>
  <tr><td>Linux Debian packaging</td><td><a href="docs/LINUX_DEB.md">LINUX_DEB.md</a></td></tr>
  <tr><td>Backup, restore, and factory reset</td><td><a href="docs/BACKUP_RESTORE.md">BACKUP_RESTORE.md</a></td></tr>
  <tr><td>PDF and XLSX export</td><td><a href="docs/PDF_EXPORT.md">PDF_EXPORT.md</a> · <a href="docs/XLSX_EXPORT.md">XLSX_EXPORT.md</a></td></tr>
  <tr><td>Receipts and barcode labels</td><td><a href="docs/THERMAL_RECEIPTS.md">THERMAL_RECEIPTS.md</a> · <a href="docs/BARCODE_LABELS.md">BARCODE_LABELS.md</a></td></tr>
  <tr><td>Bulk catalog operations</td><td><a href="docs/BULK_CATALOG.md">BULK_CATALOG.md</a></td></tr>
  <tr><td>Suppliers and purchases</td><td><a href="docs/PURCHASES.md">PURCHASES.md</a></td></tr>
</table>

## Support

Found a bug or have an idea? [Open an issue](https://github.com/denuczi/mikiosk/issues). When reporting a problem, include your operating system, the Mikiosk version shown in About, and the steps to reproduce it. Do not attach real customer data or an actual store backup.

## License

Mikiosk is released under the [MIT License](LICENSE). The bundled Noto Sans fonts are distributed under the SIL Open Font License.

<div align="center">
  <sub>Built for independent retail. Designed to keep your store's daily work in your hands.</sub>
</div>
