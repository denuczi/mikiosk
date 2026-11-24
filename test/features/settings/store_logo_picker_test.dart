import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/settings/data/store_logo_picker.dart';
import 'package:mikiosk/features/settings/domain/store_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('decodes JPEG and stores a bounded PNG', () async {
    final bytes = base64Decode(
      '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAMCAgICAgMCAgIDAwMDBAYEBAQEBAgGBgUG'
      'CQgKCgkICQkKDA8MCgsOCwkJDRENDg8QEBEQCgwSExIQEw8QEBD/wAALCAABAAEBARE'
      'A/8QAFAABAAAAAAAAAAAAAAAAAAAACf/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEA'
      'AD8AVN//2Q==',
    );
    final png = await normalizeStoreLogo(bytes);
    expect(StoreLogoPolicy.accepts(png), isTrue);
    expect(ByteData.sublistView(png).getUint32(16), 1);
    expect(ByteData.sublistView(png).getUint32(20), 1);
  });

  test(
    'rejects oversized input, unsupported formats and invalid images',
    () async {
      await expectLater(
        normalizeStoreLogo(Uint8List(StoreLogoPolicy.maxSourceBytes + 1)),
        throwsFormatException,
      );
      await expectLater(
        normalizeStoreLogo(Uint8List(64)),
        throwsFormatException,
      );
      await expectLater(
        normalizeStoreLogo(Uint8List.fromList([255, 216, 255, 0, 0, 0, 0, 0])),
        throwsA(anything),
      );
    },
  );
}
