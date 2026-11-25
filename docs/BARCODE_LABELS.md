# Product barcode labels

The **Product labels** workspace is independent from the active POS cart.
Select active products (including products with zero available stock), set the
number of copies, and explicitly generate missing codes before previewing.
Codes are persisted immediately by this operation, not by PDF export. Existing
EAN-8, EAN-13, UPC-A and printable Code 128 values are retained. The product
editor can also suggest an internal code; it is saved only with the product.

Internal Code 128 values use `MK` followed by eight random digits. Batch
assignment checks live and retired values within one transaction, versions
changed products and rolls back on invalid selections or conflicts. An existing
internal value cannot be reassigned through the ordinary product editor. Restore
of the original archived product continues to use the existing catalog policy.
These are local identifiers, not GS1-issued GTINs. Do not use them as globally
allocated retail numbers. Previously printed labels can become obsolete if a
merchant explicitly edits or archives their product's code.

## Printing

Choose A3/A4/A5/A6/Letter or a label roll (one label per page), enter physical
label width and height in millimetres, choose margins and horizontal/vertical
gaps, and optionally skip already-used slots on the first sheet. Slots start
at 1, left to right and top to bottom. Roll mode uses the exact label dimensions
as the page size. The native printer driver must support the selected media.

The default label is 70 × 40 mm, with product name and code. Store name, price
and unit are optional. A printed regular price is a snapshot of a full selling
unit with applicable taxes using the POS tax engine, without promotions,
coupons or manual discounts. The ISO currency and measured unit are retained.
Reprint after price or tax changes. Printing does not reserve stock or create
sales. The PDF uses vector barcodes and the bundled Noto Sans fonts; code and
price never truncate, while long names may shorten with a preview notice.
Unsupported glyphs use the existing explicit Unicode fallback.

The physical fit validator measures the actual encoded bar widths, reserves
at least 11 narrow modules on each side plus 2 mm outer padding, requires a
minimum 0.375 mm narrow module (approximately three dots at 203 dpi), and
rejects insufficient symbol heights. This is a conservative implementation
policy, not GS1 certification. Some smaller formats will not fit every code or
optional text combination. Enlarge the label or omit optional information.

Preview renders one page at a time. Save and print use the same PDF bytes.
Select matching media, disable fit-to-page scaling, print at actual size (100%)
and test a single label with the actual scanner before printing batches. Driver
margin, scaling, printer DPI and scanner configuration can affect readability.
Direct ZPL/TSPL, label calibration and weight/price-embedded barcode parsing are
outside this implementation. Existing general PDF exports still use their
first-page preview unless a page count is supplied to the shared dialog.

## Limits and QA

Catalog search uses the existing paged stream (30 rows per page here).
Jobs are limited to 100 distinct products, 1,000 copies and 200 pages. These
are preventive bounds, not measured device capacities. PDF rendering runs in
an isolate. The preview serializes raster requests and evicts obsolete images
from Flutter's image cache. Configuration is local to the current workspace
session; there is no new database migration or persistent printer profile.
The already locked `barcode 2.2.9` dependency is declared directly.

Run domain, repository, PDF and preview tests and the full Flutter suite. Test
actual print and scan at 203/300 dpi on Linux and Windows, including partially
used sheets, EAN/UPC scanner normalization, thermal media, long codes and
printer error/cancellation. Test memory on a modest machine with the maximum
supported job. Physical print/readability and native driver compatibility
cannot be inferred from PDF generation alone.
