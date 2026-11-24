import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

// Public named parameters keep call sites readable; the fields stay private.
// ignore_for_file: prefer_initializing_formals

import 'package:path/path.dart' as p;

import '../../../core/data/uuid_v7_generator.dart';
import '../../../core/domain/id_generator.dart';
import '../domain/product_image.dart';

enum ProductImageFormat {
  jpeg('jpg'),
  png('png'),
  webp('webp');

  const ProductImageFormat(this.extension);

  final String extension;
}

/// Validates, imports and removes application-managed product images.
///
/// The database never references the user's original file. Imported files live
/// under the application-support directory with generated names, so deleting or
/// moving the selected source cannot break a saved product.
final class ProductImageStore {
  ProductImageStore({
    required Directory baseDirectory,
    IdGenerator ids = const UuidV7Generator(),
  }) : _baseDirectory = baseDirectory,
       _ids = ids;

  final Directory _baseDirectory;
  final IdGenerator _ids;

  static const List<int> _pngSignature = <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];
  static const List<int> _jpegSignature = <int>[0xFF, 0xD8, 0xFF];

  Directory get imagesDirectory =>
      Directory(p.join(_baseDirectory.path, ProductImagePolicy.directoryName));

  /// Resolves a portable reference to its managed file, or null when the
  /// reference is missing, absolute, malformed or attempts directory traversal.
  File? fileFor(String? relativePath) {
    final filename = _managedFilename(relativePath);
    if (filename == null) return null;
    return File(p.join(imagesDirectory.path, filename));
  }

  /// Copies and validates [sourcePath] into managed storage.
  ///
  /// Returns the portable relative reference to persist. The source file is
  /// only read; it is never linked, renamed or required afterwards.
  Future<String> importFile(String sourcePath) async {
    final bytes = await _readBounded(File(sourcePath));
    final header = _inspect(bytes);
    if (header.width * header.height > ProductImagePolicy.maxPixelCount) {
      throw const ProductImageException(ProductImageErrorCode.imageTooLarge);
    }
    await _validateWithDecoder(bytes);

    final directory = imagesDirectory;
    try {
      await directory.create(recursive: true);
    } on FileSystemException catch (error) {
      throw ProductImageException(ProductImageErrorCode.storageFailure, error);
    }

    final identifier = _ids.next();
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(identifier)) {
      throw const ProductImageException(ProductImageErrorCode.storageFailure);
    }
    final destination = File(
      p.join(directory.path, '$identifier.${header.format.extension}'),
    );
    if (await destination.exists()) {
      throw const ProductImageException(ProductImageErrorCode.storageFailure);
    }
    final temporary = File('${destination.path}.tmp');
    try {
      await temporary.writeAsBytes(bytes, flush: true);
      await temporary.rename(destination.path);
    } on FileSystemException catch (error) {
      await _deleteQuietly(temporary);
      throw ProductImageException(ProductImageErrorCode.storageFailure, error);
    }
    return '${ProductImagePolicy.directoryName}/${p.basename(destination.path)}';
  }

  /// Deletes a managed image. Missing files and invalid references are ignored:
  /// cleanup must never turn a successful product save into a failure.
  Future<void> discard(String? relativePath) async {
    final file = fileFor(relativePath);
    if (file == null) return;
    await _deleteQuietly(file);
  }

  /// Removes partially written files left by an interrupted import.
  Future<void> sweepTemporaryFiles() async {
    final directory = imagesDirectory;
    if (!await directory.exists()) return;
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is File && entity.path.endsWith('.tmp')) {
          await _deleteQuietly(entity);
        }
      }
    } on FileSystemException {
      // Recovery is best effort; the catalog must remain usable.
    }
  }

  /// Deletes old, unreferenced generated images and temporary files.
  ///
  /// [referencedPaths] must include archived products: their images stay valid
  /// until the product is permanently removed. The age guard keeps an import
  /// that another operation is still preparing from being swept.
  Future<void> sweepOrphans(
    Set<String> referencedPaths, {
    Duration minimumAge = const Duration(hours: 1),
  }) async {
    final directory = imagesDirectory;
    if (!await directory.exists()) return;
    final referencedNames = <String>{};
    for (final path in referencedPaths) {
      final name = _managedFilename(path);
      if (name != null) referencedNames.add(name);
    }
    final cutoff = DateTime.now().subtract(minimumAge);
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        final isTemporary = name.endsWith('.tmp');
        if (!isTemporary && !_isManagedFilename(name)) continue;
        if (!isTemporary && referencedNames.contains(name)) continue;
        try {
          final stat = await entity.stat();
          if (stat.modified.isAfter(cutoff)) continue;
        } on FileSystemException {
          continue;
        }
        await _deleteQuietly(entity);
      }
    } on FileSystemException {
      // Recovery is best effort; never hide a usable catalog because of it.
    }
  }

  Future<Uint8List> _readBounded(File source) async {
    RandomAccessFile handle;
    try {
      handle = await source.open();
    } on FileSystemException catch (error) {
      throw ProductImageException(ProductImageErrorCode.unreadableFile, error);
    }
    try {
      final length = await handle.length();
      if (length <= 0) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
      if (length > ProductImagePolicy.maxFileBytes) {
        throw const ProductImageException(ProductImageErrorCode.fileTooLarge);
      }
      final bytes = await handle.read(length);
      if (bytes.length != length) {
        throw const ProductImageException(ProductImageErrorCode.unreadableFile);
      }
      return bytes;
    } on FileSystemException catch (error) {
      throw ProductImageException(ProductImageErrorCode.unreadableFile, error);
    } finally {
      await handle.close();
    }
  }

  _ImageHeader _inspect(Uint8List bytes) {
    if (_hasPrefix(bytes, _pngSignature)) return _readPng(bytes);
    if (_hasPrefix(bytes, _jpegSignature)) return _readJpeg(bytes);
    if (bytes.length >= 12 &&
        _ascii(bytes, 0, 4) == 'RIFF' &&
        _ascii(bytes, 8, 4) == 'WEBP') {
      return _readWebP(bytes);
    }
    throw const ProductImageException(ProductImageErrorCode.unsupportedFormat);
  }

  _ImageHeader _readPng(Uint8List bytes) {
    if (bytes.length < 24 ||
        _uint32BE(bytes, 8) != 13 ||
        _ascii(bytes, 12, 4) != 'IHDR') {
      throw const ProductImageException(ProductImageErrorCode.invalidImage);
    }
    final width = _uint32BE(bytes, 16);
    final height = _uint32BE(bytes, 20);
    if (width == 0 || height == 0 || !_hasCompletePngChunks(bytes)) {
      throw const ProductImageException(ProductImageErrorCode.invalidImage);
    }
    return _ImageHeader(ProductImageFormat.png, width, height);
  }

  /// A truncated PNG often still decodes partially. Walking every chunk and
  /// requiring image data plus IEND makes truncation a deterministic rejection.
  bool _hasCompletePngChunks(Uint8List bytes) {
    var offset = 8;
    var sawImageData = false;
    while (offset + 12 <= bytes.length) {
      final length = _uint32BE(bytes, offset);
      final type = _ascii(bytes, offset + 4, 4);
      final dataEnd = offset + 8 + length;
      if (dataEnd + 4 > bytes.length) return false;
      if (type == 'IDAT') sawImageData = true;
      if (type == 'IEND') return sawImageData && length == 0;
      offset = dataEnd + 4;
    }
    return false;
  }

  _ImageHeader _readJpeg(Uint8List bytes) {
    // Truncated JPEGs may decode partially. Requiring the end-of-image marker
    // (ignoring NUL padding some writers append) rejects those files.
    var end = bytes.length;
    while (end > 2 && bytes[end - 1] == 0x00) {
      end--;
    }
    if (end < 4 || bytes[end - 2] != 0xFF || bytes[end - 1] != 0xD9) {
      throw const ProductImageException(ProductImageErrorCode.invalidImage);
    }
    var offset = 2;
    while (offset < bytes.length) {
      while (offset < bytes.length && bytes[offset] == 0xFF) {
        offset++;
      }
      if (offset >= bytes.length) break;
      final marker = bytes[offset];
      offset++;
      if (marker == 0xD9) break;
      if (marker == 0x00 || marker == 0xD8) continue;
      if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) continue;
      if (offset + 2 > bytes.length) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
      final length = _uint16BE(bytes, offset);
      if (length < 2 || offset + length > bytes.length) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
      final isStartOfFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isStartOfFrame) {
        if (length < 7) {
          throw const ProductImageException(ProductImageErrorCode.invalidImage);
        }
        final height = _uint16BE(bytes, offset + 3);
        final width = _uint16BE(bytes, offset + 5);
        if (width == 0 || height == 0) {
          throw const ProductImageException(ProductImageErrorCode.invalidImage);
        }
        return _ImageHeader(ProductImageFormat.jpeg, width, height);
      }
      if (marker == 0xDA) break;
      offset += length;
    }
    throw const ProductImageException(ProductImageErrorCode.invalidImage);
  }

  _ImageHeader _readWebP(Uint8List bytes) {
    if (bytes.length < 16) {
      throw const ProductImageException(ProductImageErrorCode.invalidImage);
    }
    final riffSize = _uint32LE(bytes, 4);
    if (riffSize < 12 || riffSize + 8 > bytes.length) {
      throw const ProductImageException(ProductImageErrorCode.invalidImage);
    }
    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final chunk = _ascii(bytes, offset, 4);
      final size = _uint32LE(bytes, offset + 4);
      final dataStart = offset + 8;
      if (dataStart + size > bytes.length) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
      int width;
      int height;
      switch (chunk) {
        case 'VP8X':
          if (size < 10) {
            throw const ProductImageException(
              ProductImageErrorCode.invalidImage,
            );
          }
          width = _uint24LE(bytes, dataStart + 4) + 1;
          height = _uint24LE(bytes, dataStart + 7) + 1;
        case 'VP8L':
          if (size < 5 || bytes[dataStart] != 0x2F) {
            throw const ProductImageException(
              ProductImageErrorCode.invalidImage,
            );
          }
          final bits = _uint32LE(bytes, dataStart + 1);
          width = (bits & 0x3FFF) + 1;
          height = ((bits >> 14) & 0x3FFF) + 1;
        case 'VP8 ':
          if (size < 10 ||
              bytes[dataStart + 3] != 0x9D ||
              bytes[dataStart + 4] != 0x01 ||
              bytes[dataStart + 5] != 0x2A) {
            throw const ProductImageException(
              ProductImageErrorCode.invalidImage,
            );
          }
          width = _uint16LE(bytes, dataStart + 6) & 0x3FFF;
          height = _uint16LE(bytes, dataStart + 8) & 0x3FFF;
        default:
          offset = dataStart + size + (size.isOdd ? 1 : 0);
          continue;
      }
      if (width == 0 || height == 0) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
      return _ImageHeader(ProductImageFormat.webp, width, height);
    }
    throw const ProductImageException(ProductImageErrorCode.invalidImage);
  }

  Future<void> _validateWithDecoder(Uint8List bytes) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.FrameInfo? frame;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final width = descriptor.width;
      final height = descriptor.height;
      if (width <= 0 || height <= 0) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
      if (width * height > ProductImagePolicy.maxPixelCount) {
        throw const ProductImageException(ProductImageErrorCode.imageTooLarge);
      }
      final maxDimension = width > height ? width : height;
      final edge = ProductImagePolicy.validationDecodeEdge;
      final targetWidth = maxDimension <= edge
          ? width
          : (width * edge / maxDimension).round().clamp(1, width).toInt();
      final targetHeight = maxDimension <= edge
          ? height
          : (height * edge / maxDimension).round().clamp(1, height).toInt();
      codec = await descriptor.instantiateCodec(
        targetWidth: targetWidth,
        targetHeight: targetHeight,
      );
      frame = await codec.getNextFrame();
      if (frame.image.width <= 0 || frame.image.height <= 0) {
        throw const ProductImageException(ProductImageErrorCode.invalidImage);
      }
    } on ProductImageException {
      rethrow;
    } on Exception catch (error) {
      throw ProductImageException(ProductImageErrorCode.invalidImage, error);
    } finally {
      frame?.image.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  String? _managedFilename(String? relativePath) {
    if (relativePath == null) return null;
    final normalized = p.posix.normalize(relativePath);
    final segments = p.posix.split(normalized);
    if (segments.length != 2 ||
        segments.first != ProductImagePolicy.directoryName) {
      return null;
    }
    final filename = segments.last;
    if (filename.isEmpty || filename == '.' || filename == '..') return null;
    if (p.posix.basename(filename) != filename) return null;
    if (!_isManagedFilename(filename)) return null;
    return filename;
  }

  bool _isManagedFilename(String filename) {
    return RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]*\.(?:jpg|png|webp)$')
        .hasMatch(filename);
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // A leftover file is preferable to losing a still-referenced image.
    }
  }
}

final class _ImageHeader {
  const _ImageHeader(this.format, this.width, this.height);

  final ProductImageFormat format;
  final int width;
  final int height;
}

bool _hasPrefix(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var index = 0; index < prefix.length; index++) {
    if (bytes[index] != prefix[index]) return false;
  }
  return true;
}

String _ascii(Uint8List bytes, int offset, int length) =>
    String.fromCharCodes(bytes, offset, offset + length);

int _uint16BE(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint16(offset, Endian.big);

int _uint16LE(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint16(offset, Endian.little);

int _uint32BE(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint32(offset, Endian.big);

int _uint32LE(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint32(offset, Endian.little);

int _uint24LE(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16);
