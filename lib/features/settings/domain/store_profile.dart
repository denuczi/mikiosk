import 'dart:typed_data';

/// Commercial identity is independent of monetary and fiscal configuration.
enum StoreProfileField {
  businessName(120),
  legalName(160),
  taxId(80),
  phone(64),
  email(254),
  website(250),
  address(240),
  city(120),
  region(120),
  postalCode(32),
  country(120),
  receiptFooter(400);

  const StoreProfileField(this.maxLength);
  final int maxLength;

  String normalize(String value) => this == receiptFooter
      ? value.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim()
      : value.trim();

  StoreProfileValidation? validate(String raw) {
    final value = normalize(raw);
    if (value.isEmpty) {
      return this == businessName ? StoreProfileValidation.required : null;
    }
    if (value.length > maxLength) return StoreProfileValidation.tooLong;
    final controls = this == receiptFooter
        ? RegExp(r'[\x00-\x09\x0B-\x1F\x7F]')
        : RegExp(r'[\x00-\x1F\x7F]');
    if (controls.hasMatch(value)) return StoreProfileValidation.invalid;
    if (this == email &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      return StoreProfileValidation.invalidEmail;
    }
    if (this == website) {
      final uri = Uri.tryParse(value);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          RegExp(r'\s').hasMatch(value)) {
        return StoreProfileValidation.invalidWebsite;
      }
    }
    return null;
  }
}

enum StoreProfileValidation {
  required,
  tooLong,
  invalid,
  invalidEmail,
  invalidWebsite,
}

/// One small normalized PNG is stored with the profile, never an external path.
abstract final class StoreLogoPolicy {
  static const maxSourceBytes = 5 * 1024 * 1024;
  static const maxSourcePixels = 8 * 1000 * 1000;
  static const maxEdge = 512;
  static const maxStoredBytes = 2 * 1024 * 1024;

  static bool accepts(Uint8List bytes) {
    const signature = [137, 80, 78, 71, 13, 10, 26, 10];
    if (bytes.length < 33 || bytes.length > maxStoredBytes) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    final data = ByteData.sublistView(bytes);
    if (data.getUint32(8) != 13 || data.getUint32(12) != 0x49484452) {
      return false;
    }
    final width = data.getUint32(16);
    final height = data.getUint32(20);
    if (width == 0 || height == 0 || width > maxEdge || height > maxEdge) {
      return false;
    }
    // Reject incomplete PNG streams and animated content before persistence.
    var offset = 8;
    var hasData = false;
    while (offset + 12 <= bytes.length) {
      final length = data.getUint32(offset);
      final kind = data.getUint32(offset + 4);
      if (length > bytes.length - offset - 12) return false;
      if (kind == 0x6163544C) return false; // acTL (APNG)
      if (kind == 0x49444154) hasData = true; // IDAT
      offset += 12 + length;
      if (kind == 0x49454E44) {
        // IEND
        return length == 0 && hasData && offset == bytes.length;
      }
    }
    return false;
  }
}

final class StoreProfileInput {
  StoreProfileInput(Map<StoreProfileField, String> fields, {Uint8List? logo})
    : values = Map.unmodifiable({
        for (final field in StoreProfileField.values)
          field: field.normalize(fields[field] ?? ''),
      }),
      logo = logo == null
          ? null
          : Uint8List.fromList(logo).asUnmodifiableView() {
    for (final field in StoreProfileField.values) {
      if (field.validate(values[field]!) != null) {
        throw ArgumentError('Invalid store profile field: ${field.name}');
      }
    }
    final image = this.logo;
    if (image != null && !StoreLogoPolicy.accepts(image)) {
      throw ArgumentError('Invalid normalized store logo');
    }
  }

  final Map<StoreProfileField, String> values;
  final Uint8List? logo;

  String operator [](StoreProfileField field) => values[field]!;
}

final class StoreBusinessProfile {
  const StoreBusinessProfile({
    required this.storeId,
    required this.rowVersion,
    required this.currencyCode,
    required this.details,
  });

  final String storeId;
  final int rowVersion;
  final String currencyCode;
  final StoreProfileInput details;
}

final class StoreProfileConflict implements Exception {
  const StoreProfileConflict();
}

abstract interface class StoreProfileRepository {
  Future<StoreBusinessProfile> load();
  Future<StoreBusinessProfile> save(
    StoreBusinessProfile original,
    StoreProfileInput input,
  );
}

typedef StoreLogoPicker = Future<Uint8List?> Function();
