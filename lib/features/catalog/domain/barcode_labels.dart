import 'dart:math';

import 'package:barcode/barcode.dart';

import 'catalog_barcode.dart';
import 'catalog_models.dart';

/// The same exact value is stored, printed and looked up by the POS.
String newInternalBarcode() =>
    'MK${Random.secure().nextInt(100000000).toString().padLeft(8, '0')}';

bool isInternalBarcode(String code) => RegExp(r'^MK[0-9]{8}$').hasMatch(code);

Barcode labelBarcode(String code) {
  if (!isValidCatalogBarcode(code)) {
    throw const FormatException('Invalid barcode value');
  }
  final barcode = switch (catalogBarcodeKind(code)) {
    CatalogBarcodeKind.ean8 => Barcode.ean8(),
    CatalogBarcodeKind.upca => Barcode.upcA(),
    CatalogBarcodeKind.ean13 => Barcode.ean13(),
    CatalogBarcodeKind.code128 => Barcode.code128(),
  };
  barcode.verify(code);
  return barcode;
}

abstract interface class BarcodeLabelRepository {
  Future<List<CatalogItem>> loadLabelProducts(List<String> ids);

  /// Assign only missing codes. All selected active products must still exist.
  Future<List<CatalogItem>> generateMissingLabelCodes(
    List<String> ids, {
    required String deviceId,
    required int timestampUtcMs,
  });
}

const maxLabelProducts = 100;
const maxLabelCopies = 1000;
const maxLabelPages = 200;

enum LabelPaper {
  a3(297, 420),
  a4(210, 297),
  a5(148, 210),
  a6(105, 148),
  letter(215.9, 279.4),
  roll(0, 0);

  const LabelPaper(this.width, this.height);
  final double width, height;
}

/// Physical dimensions in mm. One label per page in roll mode.
final class BarcodeLabelLayout {
  BarcodeLabelLayout({
    required this.paper,
    required this.width,
    required this.height,
    required double margin,
    required double gap,
    double? verticalMargin,
    double? verticalGap,
    this.firstSlot = 1,
  }) : margin = paper == LabelPaper.roll ? 0 : margin,
       gap = paper == LabelPaper.roll ? 0 : gap,
       verticalMargin = paper == LabelPaper.roll ? 0 : verticalMargin ?? margin,
       verticalGap = paper == LabelPaper.roll ? 0 : verticalGap ?? gap {
    if (!width.isFinite ||
        !height.isFinite ||
        width < 25 ||
        width > 150 ||
        height < 20 ||
        height > 100 ||
        !margin.isFinite ||
        !gap.isFinite ||
        margin < 0 ||
        margin > 30 ||
        gap < 0 ||
        gap > 15 ||
        !this.verticalMargin.isFinite ||
        this.verticalMargin < 0 ||
        this.verticalMargin > 30 ||
        !this.verticalGap.isFinite ||
        this.verticalGap < 0 ||
        this.verticalGap > 15 ||
        columns < 1 ||
        rows < 1 ||
        firstSlot < 1 ||
        firstSlot > capacity) {
      throw const FormatException('Invalid label layout');
    }
  }

  final LabelPaper paper;
  final double width, height, margin, gap, verticalMargin, verticalGap;
  final int firstSlot;
  double get paperWidth => paper == LabelPaper.roll ? width : paper.width;
  double get paperHeight => paper == LabelPaper.roll ? height : paper.height;
  int get columns =>
      ((paperWidth - margin * 2 + gap + 1e-8) / (width + gap)).floor();
  int get rows =>
      ((paperHeight - verticalMargin * 2 + verticalGap + 1e-8) /
              (height + verticalGap))
          .floor();
  int get capacity => columns * rows;

  int pages(int copies) {
    if (copies < 1 || copies > maxLabelCopies) {
      throw const FormatException('Too many or no labels');
    }
    final count = (copies + firstSlot - 1 + capacity - 1) ~/ capacity;
    if (count > maxLabelPages) {
      throw const FormatException('Too many label pages');
    }
    return count;
  }

  ({int page, double x, double y}) position(int index) {
    if (index < 0 || index >= maxLabelCopies) {
      throw RangeError.value(index);
    }
    final absolute = index + firstSlot - 1;
    final slot = absolute % capacity;
    return (
      page: absolute ~/ capacity,
      x: margin + (slot % columns) * (width + gap),
      y: verticalMargin + (slot ~/ columns) * (height + verticalGap),
    );
  }
}

/// Measure actual encoded bars, not the length of the human-readable value.
/// Reserve 11 modules on each side, plus a 2 mm outer inset on each side.
/// Use at least three dots at 203 dpi (0.375 mm) per narrow module.
final class LabelBarcodeGeometry {
  LabelBarcodeGeometry(String code, double width, double height) {
    final barcode = labelBarcode(code);
    final bars = barcode
        .make(code, width: 1000, height: 100, drawText: false)
        .whereType<BarcodeBar>()
        .where((bar) => bar.width > 0);
    final narrow = bars.fold<double>(
      double.infinity,
      (a, b) => min(a, b.width),
    );
    if (!narrow.isFinite || !width.isFinite || !height.isFinite) {
      throw const FormatException('Invalid barcode geometry');
    }
    final ratio = narrow / 1000;
    barWidth = min((width - 4) / (1 + 22 * ratio), .4 / ratio);
    moduleWidth = barWidth * ratio;
    final ean = catalogBarcodeKind(code) != CatalogBarcodeKind.code128;
    // Do not claim GS1 certification: this is a conservative legibility floor.
    final minHeight = ean
        ? (code.length == 8 ? 18.0 : 23.0) * moduleWidth / .33
        : max(12.0, barWidth * .15);
    if (moduleWidth < .375 || height < minHeight) {
      throw const FormatException('Barcode does not fit the physical label');
    }
  }

  late final double barWidth, moduleWidth;
}
