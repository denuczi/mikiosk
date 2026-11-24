import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';

import '../domain/store_profile.dart';

/// Accepts static PNG/JPEG images, bounds input and decoding, then re-encodes
/// a small PNG. No original path, metadata or externally linked file survives.
Future<Uint8List?> pickStoreLogo() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(label: 'PNG / JPEG', extensions: ['png', 'jpg', 'jpeg']),
    ],
  );
  if (file == null) return null;
  final source = File(file.path);
  final stat = await source.stat();
  if (stat.type != FileSystemEntityType.file ||
      stat.size > StoreLogoPolicy.maxSourceBytes) {
    throw const FormatException('Invalid logo file');
  }
  final handle = await source.open();
  late final Uint8List bytes;
  try {
    bytes = await handle.read(StoreLogoPolicy.maxSourceBytes + 1);
  } finally {
    await handle.close();
  }
  return normalizeStoreLogo(bytes);
}

Future<Uint8List> normalizeStoreLogo(Uint8List bytes) async {
  if (bytes.length < 8 || bytes.length > StoreLogoPolicy.maxSourceBytes) {
    throw const FormatException('Invalid logo size');
  }
  const pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];
  var png = true;
  for (var i = 0; i < pngSignature.length; i++) {
    if (bytes[i] != pngSignature[i]) {
      png = false;
      break;
    }
  }
  final jpeg = bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
  if (!png && !jpeg) throw const FormatException('Unsupported logo format');
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final width = descriptor.width;
      final height = descriptor.height;
      if (width <= 0 ||
          height <= 0 ||
          width > StoreLogoPolicy.maxSourcePixels ~/ height) {
        throw const FormatException('Logo dimensions too large');
      }
      final edge = math.max(width, height);
      final targetWidth = math.max(
        1,
        (width * StoreLogoPolicy.maxEdge) ~/ edge,
      );
      final targetHeight = math.max(
        1,
        (height * StoreLogoPolicy.maxEdge) ~/ edge,
      );
      final codec = await descriptor.instantiateCodec(
        targetWidth: edge > StoreLogoPolicy.maxEdge ? targetWidth : width,
        targetHeight: edge > StoreLogoPolicy.maxEdge ? targetHeight : height,
      );
      try {
        if (codec.frameCount != 1) throw const FormatException('Animated logo');
        final frame = await codec.getNextFrame();
        try {
          final data = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (data == null) throw const FormatException('Logo encoding failed');
          final result = data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
          if (!StoreLogoPolicy.accepts(result)) {
            throw const FormatException('Invalid encoded logo');
          }
          return result;
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}
