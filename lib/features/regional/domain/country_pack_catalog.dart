import '../../../core/domain/money.dart';
import '../../../core/domain/currency_profiles.dart';
import 'country_pack.dart';

/// Monetary profiles only. They do not authorize fiscal receipts or infer
/// tax rates, cash denominations or exchange rates from a country or language.
final class CountryPackCatalog {
  CountryPackCatalog(CountryPack generic)
    : packs = List<CountryPack>.unmodifiable([
        generic,
        for (final (code, digits, locale) in supportedCurrencyProfiles)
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
