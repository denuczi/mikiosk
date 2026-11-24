import '../../../core/domain/money.dart';
import 'country_pack.dart';

/// Monetary profiles only. They do not authorize fiscal receipts or infer
/// tax rates, cash denominations or exchange rates from a country or language.
final class CountryPackCatalog {
  CountryPackCatalog(CountryPack generic)
    : packs = List<CountryPack>.unmodifiable([
        generic,
        for (final (code, digits, locale) in _profiles)
          CountryPack(
            id: 'currency-${code.toLowerCase()}',
            version: 1,
            locale: locale,
            currency: Currency(code, digits),
            cashRoundingMinorUnits: 1,
            fiscalMode: 'non_fiscal',
          ),
      ]) {
    if (generic.id != 'generic' ||
        generic.version != 1 ||
        generic.currency != Currency('USD', 2)) {
      throw const FormatException('Unexpected legacy currency profile');
    }
  }

  static const _profiles = [
    ('ARS', 2, 'es-AR'),
    ('BOB', 2, 'es-BO'),
    ('BRL', 2, 'pt-BR'),
    ('CAD', 2, 'en-CA'),
    ('CLP', 0, 'es-CL'),
    ('COP', 2, 'es-CO'),
    ('EUR', 2, 'es-ES'),
    ('GBP', 2, 'en-GB'),
    ('MXN', 2, 'es-MX'),
    ('PEN', 2, 'es-PE'),
    ('PYG', 0, 'es-PY'),
    ('UYU', 2, 'es-UY'),
  ];

  final List<CountryPack> packs;

  /// Never substitute USD or reinterpret minor units for an unknown profile.
  CountryPack resolve(String id, int version, String currencyCode) {
    for (final pack in packs) {
      if (pack.id == id &&
          pack.version == version &&
          pack.currency.code == currencyCode) {
        return pack;
      }
    }
    throw StateError('Unsupported saved monetary profile');
  }
}
