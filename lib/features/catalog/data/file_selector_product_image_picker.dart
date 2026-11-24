import 'package:file_selector/file_selector.dart';

import '../domain/product_image_picker.dart';

/// Uses the official cross-platform file dialog. The dialog filter improves the
/// selection experience but is not a security boundary: the image store always
/// validates the selected bytes before accepting them.
final class FileSelectorProductImagePicker implements ProductImagePicker {
  const FileSelectorProductImagePicker();

  static const XTypeGroup _images = XTypeGroup(
    label: 'Images',
    extensions: <String>['jpg', 'jpeg', 'png', 'webp'],
  );

  @override
  Future<String?> pickImagePath() async {
    final file = await openFile(
      acceptedTypeGroups: const <XTypeGroup>[_images],
    );
    return file?.path;
  }
}
