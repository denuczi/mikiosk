import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';

/// Only bytes, never Flutter objects, cross the rendering isolate.
final class PdfFontData {
  const PdfFontData(this.regular, this.bold);
  final ByteData regular;
  final ByteData bold;
}

/// Measure against the same static TrueType fonts used by the PDF renderer.
final class PdfTypography {
  PdfTypography(PdfFontData fonts)
    : _regular = TtfParser(fonts.regular),
      _bold = TtfParser(fonts.bold);

  final TtfParser _regular;
  final TtfParser _bold;
  bool hadUnsupported = false;

  bool _hasGlyph(TtfParser font, int rune) {
    final glyph = font.charToGlyphIndexMap[rune];
    return glyph != null && glyph != 0 && font.glyphInfoMap.containsKey(glyph);
  }

  /// Noto Sans covers Latin, Greek, Cyrillic and many currency symbols, not
  /// every Unicode script. Explicitly preserve the code of missing glyphs.
  String safeText(String input) {
    final result = StringBuffer();
    for (final rune in input.runes) {
      if (rune == 9 ||
          rune == 10 ||
          rune == 13 ||
          rune == 0xa0 ||
          rune == 0x202f) {
        result.write(' ');
      } else if (rune >= 32 &&
          rune != 127 &&
          rune <= 0xffff &&
          _hasGlyph(_regular, rune) &&
          _hasGlyph(_bold, rune)) {
        result.writeCharCode(rune);
      } else if (rune == 0x2212) {
        // Some older Noto Sans releases lack the mathematical minus.
        result.write('-');
      } else {
        hadUnsupported = true;
        result.write('[U+${rune.toRadixString(16).toUpperCase()}]');
      }
    }
    return result.toString();
  }

  double _glyphWidth(TtfParser font, int rune) {
    final glyph = font.charToGlyphIndexMap[rune]!;
    final metrics = font.glyphInfoMap[glyph]!;
    // Include overhangs, not just the distance to the next glyph.
    return math.max(metrics.advanceWidth, metrics.width) +
        math.max(0.0, -metrics.left);
  }

  double measure(String input, double size, {bool strong = false}) {
    final font = strong ? _bold : _regular;
    return safeText(input).runes
        .fold<double>(0, (sum, rune) => sum + _glyphWidth(font, rune) * size);
  }

  /// Leave a small margin for layout differences and split unbroken strings
  /// (barcodes, URLs, etc.) before constructing a physical table row.
  String wrap(String input, double width, double size, {bool strong = false}) {
    if (!width.isFinite || !size.isFinite || width <= 0 || size <= 0) {
      throw ArgumentError('Invalid text width');
    }
    final value = safeText(input);
    final font = strong ? _bold : _regular;
    final limit = width / size * .95;
    final lines = <String>[];
    var start = 0;
    while (start < value.length) {
      var end = start;
      var used = 0.0;
      var space = -1;
      while (end < value.length) {
        final rune = value.codeUnitAt(end);
        final next = _glyphWidth(font, rune);
        if (next > limit) {
          throw ArgumentError('Document column too narrow for font');
        }
        if (end > start && used + next > limit) {
          break;
        }
        used += next;
        if (rune == 32) {
          space = end;
        }
        end++;
      }
      if (end < value.length &&
          space > start &&
          space - start >= (end - start) ~/ 2) {
        end = space;
      }
      lines.add(value.substring(start, end));
      start = end;
      while (start < value.length && value.codeUnitAt(start) == 32) {
        start++;
      }
    }
    return lines.join('\n');
  }
}
