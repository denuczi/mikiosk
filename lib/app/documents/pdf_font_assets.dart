import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'pdf_typography.dart';

/// Load bundled assets on the UI isolate. Do not use OS fonts or the network.
Future<PdfFontData> loadPdfFonts() async {
  Future<ByteData> load(String path) async {
    final data = await rootBundle.load(path);
    // TtfParser reads the backing buffer; provide an exact zero-offset copy.
    return ByteData.sublistView(
      Uint8List.fromList(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      ),
    );
  }

  return PdfFontData(
    await load('assets/fonts/pdf/NotoSans-Regular.ttf'),
    await load('assets/fonts/pdf/NotoSans-Bold.ttf'),
  );
}
