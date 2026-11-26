import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../domain/bulk_catalog.dart';

const _expandedLimit = 12 * 1024 * 1024;

/// Bound the actual decompression before the workbook library sees the input.
/// Accept ordinary, single-disk ZIP32 Office workbooks only.
void validateCatalogWorkbook(Uint8List bytes) {
  final view = ByteData.sublistView(bytes);
  int u16(int at) => view.getUint16(at, Endian.little);
  int u32(int at) => view.getUint32(at, Endian.little);
  Never invalid() =>
      throw const FormatException('Invalid or oversized workbook');
  if (bytes.length < 22 || u32(0) != 0x04034b50) {
    invalid();
  }
  var end = bytes.length - 22;
  while (end >= 0 && bytes.length - end <= 65557) {
    if (u32(end) == 0x06054b50 && end + 22 + u16(end + 20) == bytes.length) {
      break;
    }
    end--;
  }
  if (end < 0 ||
      bytes.length - end > 65557 ||
      u16(end + 4) != 0 ||
      u16(end + 6) != 0 ||
      u16(end + 8) != u16(end + 10)) {
    invalid();
  }
  final count = u16(end + 10);
  final directory = u32(end + 16);
  if (count < 1 || count > 128 || directory + u32(end + 12) != end) {
    invalid();
  }
  var cursor = directory;
  var expanded = 0;
  final names = <String>{};
  final intervals = <(int, int)>[];
  for (var i = 0; i < count; i++) {
    if (cursor + 46 > end || u32(cursor) != 0x02014b50) {
      invalid();
    }
    final flags = u16(cursor + 8);
    final method = u16(cursor + 10);
    final compressed = u32(cursor + 20);
    final size = u32(cursor + 24);
    final nameLength = u16(cursor + 28);
    final extraLength = u16(cursor + 30);
    final commentLength = u16(cursor + 32);
    final local = u32(cursor + 42);
    final next = cursor + 46 + nameLength + extraLength + commentLength;
    if (next > end ||
        nameLength == 0 ||
        u16(cursor + 34) != 0 ||
        (flags & ~0x080e) != 0 ||
        (method != 0 && method != 8) ||
        size > _expandedLimit - expanded ||
        local + 30 > directory) {
      invalid();
    }
    final name = utf8.decode(
      bytes.sublist(cursor + 46, cursor + 46 + nameLength),
    );
    if (!names.add(name) ||
        name.contains('..') ||
        name.contains('\\') ||
        name.startsWith('/') ||
        name.toLowerCase().contains('vbaproject')) {
      invalid();
    }
    if (u32(local) != 0x04034b50 ||
        u16(local + 6) != flags ||
        u16(local + 8) != method ||
        u16(local + 26) != nameLength ||
        local + 30 + nameLength > directory) {
      invalid();
    }
    final localName = utf8.decode(
      bytes.sublist(local + 30, local + 30 + nameLength),
    );
    if (localName != name) {
      invalid();
    }
    final start = local + 30 + nameLength + u16(local + 28);
    final stop = start + compressed;
    if (stop > directory || intervals.any((r) => local < r.$2 && stop > r.$1)) {
      invalid();
    }
    intervals.add((local, stop));
    if ((flags & 8) == 0 &&
        (u32(local + 18) != compressed || u32(local + 22) != size)) {
      invalid();
    }
    final xml = name.endsWith('.xml') || name.endsWith('.rels');
    final sink = _BoundedSink(size, xml);
    if (method == 0) {
      if (compressed != size) {
        invalid();
      }
      sink.add(Uint8List.sublistView(bytes, start, stop));
      sink.close();
    } else {
      final decoder = ZLibDecoder(raw: true).startChunkedConversion(sink);
      for (var offset = start; offset < stop; offset += 1024) {
        final nextOffset = offset + 1024 < stop ? offset + 1024 : stop;
        decoder.add(Uint8List.sublistView(bytes, offset, nextOffset));
      }
      decoder.close();
    }
    if (sink.length != size) {
      invalid();
    }
    if (xml) {
      final text = utf8.decode(sink.data.takeBytes());
      if (text.contains('<!DOCTYPE') || text.contains('<!ENTITY')) {
        invalid();
      }
      if (name.startsWith('xl/worksheets/') && name.endsWith('.xml')) {
        // Check worksheet coordinates before the decoder can allocate rows.
        final coordinates = RegExp(
          r'''\b(?:r|ref|sqref)\s*=\s*["']([^"']+)["']''',
        );
        for (final match in coordinates.allMatches(text)) {
          for (final address in RegExp(
            r'\$?([A-Za-z]+)\$?([0-9]+)',
          ).allMatches(match.group(1)!)) {
            final letters = address.group(1)!.toUpperCase();
            final row = int.tryParse(address.group(2)!);
            if (row == null ||
                row > bulkCatalogLimit + 1 ||
                letters.length != 1 ||
                letters.codeUnitAt(0) > 80) {
              invalid();
            }
          }
          // Row elements carry a numeric r attribute, without a column.
          final row = int.tryParse(match.group(1)!);
          if (row != null && row > bulkCatalogLimit + 1) {
            invalid();
          }
        }
      }
    }
    expanded += size;
    cursor = next;
  }
  if (cursor != end ||
      !names.contains('[Content_Types].xml') ||
      !names.contains('xl/workbook.xml')) {
    invalid();
  }
}

final class _BoundedSink implements Sink<List<int>> {
  _BoundedSink(this.limit, this.keep);
  final int limit;
  final bool keep;
  final data = BytesBuilder(copy: false);
  int length = 0;
  @override
  void add(List<int> chunk) {
    if (chunk.length > limit - length) {
      throw const FormatException('Workbook expands beyond declared size');
    }
    length += chunk.length;
    if (keep) {
      data.add(chunk);
    }
  }

  @override
  void close() {}
}
