import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/features/regional/domain/country_pack.dart';

Map<String, Object?> fixture() => {
  'schemaVersion': 1,
  'id': 'generic',
  'version': 1,
  'locale': 'en',
  'currency': <String, Object?>{'code': 'USD', 'fractionDigits': 2},
  'receipt': <String, Object?>{'fiscalMode': 'non_fiscal'},
  'taxes': <Object?>[],
  'cashRoundingMinorUnits': 1,
};

void main() {
  test('reads a validated non-fiscal pack', () {
    final pack = CountryPack.fromJson(fixture());
    expect(pack.id, 'generic');
    expect(pack.currency.code, 'USD');
    expect(pack.fiscalMode, 'non_fiscal');
  });

  test('rejects unknown schema versions instead of guessing defaults', () {
    expect(
      () => CountryPack.fromJson({...fixture(), 'schemaVersion': 2}),
      throwsFormatException,
    );
  });

  test('does not accidentally enable unsupported fiscal features', () {
    final data = fixture();
    data['receipt'] = <String, Object?>{'fiscalMode': 'electronic'};
    expect(() => CountryPack.fromJson(data), throwsFormatException);
  });

  test('does not accept tax rules before the audited tax engine exists', () {
    final data = fixture();
    data['taxes'] = [
      <String, Object?>{'rate': '21'},
    ];
    expect(() => CountryPack.fromJson(data), throwsFormatException);
  });

  test('rejects invalid amount precision', () {
    final data = fixture();
    data['currency'] = <String, Object?>{'code': 'USD', 'fractionDigits': 4};
    expect(() => CountryPack.fromJson(data), throwsRangeError);
  });
}
