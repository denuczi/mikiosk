import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/id_generator.dart';
import 'package:mikiosk/features/catalog/data/product_image_store.dart';
import 'package:mikiosk/features/catalog/domain/product_image.dart';

/// Deterministic identifiers keep managed filenames stable across test runs.
final class _SequenceIds implements IdGenerator {
  var _value = 0;

  @override
  String next() => 'image-${++_value}';
}

/// 1x1 images generated with ImageMagick. They exercise the real Flutter
/// decoder rather than a mock, so truncation and corruption are meaningful.
final Uint8List _validPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAAIGNIUk0AAHomAACAhAAA'
  '+gAAAIDoAAB1MAAA6mAAADqYAAAXcJy6UTwAAAAGYktHRAD/AP8A/6C9p5MAAAAHdE'
  'lNRQfqCxgAIS++OPSfAAAADElEQVQI12P4//8/AAX+Av7czFnnAAAAJXRFWHRkYXRl'
  'OmNyZWF0ZQAyMDI2LTExLTI0VDAwOjMzOjQ3KzAwOjAw/922WgAAACV0RVh0ZGF0ZTpt'
  'b2RpZnkAMjAyNi0xMS0yNFQwMDozMzo0NyswMDowMI6ADuYAAAAodEVYdGRhdGU6dGlt'
  'ZXN0YW1wADIwMjYtMTEtMjRUMDA6MzM6NDcrMDA6MDDZlS85AAAAAElFTkSuQmCC',
);
final Uint8List _validJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAMCAgICAgMCAgIDAwMDBAYEBAQEBAgGBgUG'
  'CQgKCgkICQkKDA8MCgsOCwkJDRENDg8QEBEQCgwSExIQEw8QEBD/wAALCAABAAEBARE'
  'A/8QAFAABAAAAAAAAAAAAAAAAAAAACf/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEA'
  'AD8AVN//2Q==',
);
final Uint8List _validWebp = base64Decode(
  'UklGRiQAAABXRUJQVlA4IBgAAAAwAQCdASoBAAEAAgA0JaQAA3AA/vuUAAA=',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory sandbox;
  late Directory base;
  late ProductImageStore store;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('mikiosk_images_');
    base = Directory('${sandbox.path}/support');
    await base.create(recursive: true);
    store = ProductImageStore(baseDirectory: base, ids: _SequenceIds());
  });

  tearDown(() async {
    if (await sandbox.exists()) {
      await sandbox.delete(recursive: true);
    }
  });

  Future<File> sourceFile(String name, List<int> bytes) async {
    final file = File('${sandbox.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Matcher throwsImageError(ProductImageErrorCode code) => throwsA(
    isA<ProductImageException>().having((error) => error.code, 'code', code),
  );

  test('imports PNG, JPEG and WebP with generated managed names', () async {
    final png = await sourceFile('photo.png', _validPng);
    final jpeg = await sourceFile('photo.jpg', _validJpeg);
    final webp = await sourceFile('photo.webp', _validWebp);

    final references = <String>[
      await store.importFile(png.path),
      await store.importFile(jpeg.path),
      await store.importFile(webp.path),
    ];

    expect(references, [
      'product-images/image-1.png',
      'product-images/image-2.jpg',
      'product-images/image-3.webp',
    ]);
    for (final reference in references) {
      final managed = store.fileFor(reference);
      expect(managed, isNotNull);
      expect(await managed!.exists(), isTrue);
      expect(await managed.readAsBytes(), isNotEmpty);
    }
    // The user's source files are read, never moved or modified.
    expect(await png.exists(), isTrue);
    expect(await jpeg.exists(), isTrue);
    expect(await webp.exists(), isTrue);
  });

  test('imported images survive removal of the original source', () async {
    final source = await sourceFile('temporary.png', _validPng);
    final reference = await store.importFile(source.path);
    await source.delete();
    final managed = store.fileFor(reference);
    expect(managed, isNotNull);
    expect(await managed!.exists(), isTrue);
  });

  test('rejects unsupported signatures regardless of the file name', () async {
    final svg = await sourceFile(
      'vector.png',
      utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"></svg>'),
    );
    final gif = await sourceFile('animation.jpg', <int>[
      0x47,
      0x49,
      0x46,
      0x38,
      0x39,
      0x61,
      0x01,
      0x00,
    ]);
    final text = await sourceFile('notes.webp', utf8.encode('not an image'));

    await expectLater(
      store.importFile(svg.path),
      throwsImageError(ProductImageErrorCode.unsupportedFormat),
    );
    await expectLater(
      store.importFile(gif.path),
      throwsImageError(ProductImageErrorCode.unsupportedFormat),
    );
    await expectLater(
      store.importFile(text.path),
      throwsImageError(ProductImageErrorCode.unsupportedFormat),
    );
    expect(await store.imagesDirectory.exists(), isFalse);
  });

  test('rejects files larger than the centralized limit', () async {
    final large = File('${sandbox.path}/large.png');
    final handle = await large.open(mode: FileMode.write);
    try {
      await handle.writeFrom(_validPng);
      await handle.setPosition(ProductImagePolicy.maxFileBytes);
      await handle.writeByte(0);
    } finally {
      await handle.close();
    }
    expect(await large.length(), greaterThan(ProductImagePolicy.maxFileBytes));
    await expectLater(
      store.importFile(large.path),
      throwsImageError(ProductImageErrorCode.fileTooLarge),
    );
  });

  test(
    'rejects an image whose declared resolution exceeds the limit',
    () async {
      final huge = await sourceFile(
        'huge.png',
        _pngWithDeclaredSize(6000, 6000),
      );
      await expectLater(
        store.importFile(huge.path),
        throwsImageError(ProductImageErrorCode.imageTooLarge),
      );
    },
  );

  test('rejects dimensions that could overflow a signed pixel count', () async {
    final source = await sourceFile(
      'overflow.png',
      _pngWithDeclaredSize(0xFFFFFFFF, 0xFFFFFFFF),
    );
    await expectLater(
      store.importFile(source.path),
      throwsImageError(ProductImageErrorCode.imageTooLarge),
    );
  });

  test('rejects truncated and structurally damaged images', () async {
    final truncatedPng = await sourceFile(
      'truncated.png',
      _validPng.sublist(0, _validPng.length ~/ 2),
    );
    final truncatedJpeg = await sourceFile(
      'truncated.jpg',
      _validJpeg.sublist(0, _validJpeg.length - 2),
    );
    final corruptedPng = await sourceFile('corrupted.png', <int>[
      ..._validPng.sublist(0, 8),
      ...List<int>.filled(64, 0x7A),
    ]);
    final empty = await sourceFile('empty.png', const <int>[]);

    await expectLater(
      store.importFile(truncatedPng.path),
      throwsImageError(ProductImageErrorCode.invalidImage),
    );
    await expectLater(
      store.importFile(truncatedJpeg.path),
      throwsImageError(ProductImageErrorCode.invalidImage),
    );
    await expectLater(
      store.importFile(corruptedPng.path),
      throwsImageError(ProductImageErrorCode.invalidImage),
    );
    await expectLater(
      store.importFile(empty.path),
      throwsImageError(ProductImageErrorCode.invalidImage),
    );
  });

  test('rejects animated PNG and WebP headers before decoding', () async {
    final png = BytesBuilder(copy: false)..add(_validPng.sublist(0, 33));
    _addChunk(png, 'acTL', const <int>[0, 0, 0, 2, 0, 0, 0, 0]);
    png.add(_validPng.sublist(33));
    final animatedPng = await sourceFile('animated.png', png.takeBytes());
    final webp = BytesBuilder(copy: false)
      ..add(ascii.encode('RIFF'))
      ..add(const <int>[22, 0, 0, 0])
      ..add(ascii.encode('WEBPVP8X'))
      ..add(const <int>[10, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
    final animatedWebp = await sourceFile('animated.webp', webp.takeBytes());
    await expectLater(
      store.importFile(animatedPng.path),
      throwsImageError(ProductImageErrorCode.invalidImage),
    );
    await expectLater(
      store.importFile(animatedWebp.path),
      throwsImageError(ProductImageErrorCode.invalidImage),
    );
  });

  test('reports missing and unreadable source files', () async {
    await expectLater(
      store.importFile('${sandbox.path}/missing.png'),
      throwsImageError(ProductImageErrorCode.unreadableFile),
    );
  });

  test('fileFor refuses absolute, traversing and unrelated references', () {
    expect(store.fileFor(null), isNull);
    expect(store.fileFor('image.png'), isNull);
    expect(store.fileFor('other/image.png'), isNull);
    expect(store.fileFor('product-images/../secret.png'), isNull);
    expect(store.fileFor('product-images/../product-images/photo.png'), isNull);
    expect(store.fileFor('product-images/./photo.png'), isNull);
    expect(store.fileFor('product-images//photo.png'), isNull);
    expect(store.fileFor('/etc/passwd'), isNull);
    expect(store.fileFor('product-images/notes.txt'), isNull);
    expect(store.fileFor('product-images/photo.png'), isNotNull);
  });

  test(
    'discard only removes managed files and ignores missing files',
    () async {
      final source = await sourceFile('photo.png', _validPng);
      final reference = await store.importFile(source.path);
      final managed = store.fileFor(reference)!;

      await store.discard(reference);
      expect(await managed.exists(), isFalse);
      await store.discard(reference);
      await store.discard('product-images/missing.png');
      await store.discard('product-images/../outside.png');
      expect(await source.exists(), isTrue);
    },
  );

  test('temporary files left by interrupted imports are swept', () async {
    final directory = store.imagesDirectory;
    await directory.create(recursive: true);
    final temporary = File('${directory.path}/abandoned.png.tmp');
    await temporary.writeAsBytes(const <int>[1, 2, 3]);
    final complete = File('${directory.path}/kept.png');
    await complete.writeAsBytes(_validPng);

    await Future<void>.delayed(const Duration(milliseconds: 5));
    await store.sweepOrphans({
      'product-images/kept.png',
    }, minimumAge: Duration.zero);

    expect(await temporary.exists(), isFalse);
    expect(await complete.exists(), isTrue);
  });

  test('orphan sweep keeps referenced, recent and foreign files', () async {
    final directory = store.imagesDirectory;
    await directory.create(recursive: true);
    final referenced = File('${directory.path}/referenced.png');
    final orphan = File('${directory.path}/orphan.png');
    final foreign = File('${directory.path}/notes.txt');
    final temporary = File('${directory.path}/interrupted.png.tmp');
    final foreignTemporary = File('${directory.path}/notes.txt.tmp');
    for (final file in [
      referenced,
      orphan,
      foreign,
      temporary,
      foreignTemporary,
    ]) {
      await file.writeAsBytes(_validPng);
    }

    await Future<void>.delayed(const Duration(milliseconds: 5));
    await store.sweepOrphans({
      'product-images/referenced.png',
    }, minimumAge: Duration.zero);

    expect(await referenced.exists(), isTrue);
    expect(await orphan.exists(), isFalse);
    expect(await temporary.exists(), isFalse);
    expect(await foreign.exists(), isTrue);
    expect(await foreignTemporary.exists(), isTrue);
  });

  test('orphan sweep respects the minimum age for in-flight imports', () async {
    final directory = store.imagesDirectory;
    await directory.create(recursive: true);
    final fresh = File('${directory.path}/fresh.png');
    await fresh.writeAsBytes(_validPng);
    final temporary = File('${directory.path}/fresh.png.tmp');
    await temporary.writeAsBytes(_validPng);

    await store.sweepOrphans(
      const <String>{},
      minimumAge: const Duration(hours: 1),
    );

    expect(await fresh.exists(), isTrue);
    expect(await temporary.exists(), isTrue);
  });
}

/// Builds a structurally complete PNG with a deliberately huge IHDR. Export
/// validation rejects it before any decoder allocates pixel memory.
Uint8List _pngWithDeclaredSize(int width, int height) {
  final bytes = BytesBuilder(copy: false);
  bytes.add(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  final header = ByteData(13)
    ..setUint32(0, width, Endian.big)
    ..setUint32(4, height, Endian.big)
    ..setUint8(8, 8)
    ..setUint8(9, 6)
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  _addChunk(bytes, 'IHDR', header.buffer.asUint8List());
  _addChunk(bytes, 'IDAT', const <int>[0x78, 0x9C, 0x03, 0x00, 0x00, 0x00]);
  _addChunk(bytes, 'IEND', const <int>[]);
  return bytes.takeBytes();
}

void _addChunk(BytesBuilder target, String type, List<int> data) {
  final length = ByteData(4)..setUint32(0, data.length, Endian.big);
  target
    ..add(length.buffer.asUint8List())
    ..add(ascii.encode(type))
    ..add(data)
    // The store validates chunk boundaries; PNG CRCs are ignored here.
    ..add(const <int>[0, 0, 0, 0]);
}
