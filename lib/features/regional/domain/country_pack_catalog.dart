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
    ('CRC', 2, 'es-CR'),
    ('GTQ', 2, 'es-GT'),
    ('HNL', 2, 'es-HN'),
    ('NIO', 2, 'es-NI'),
    ('DOP', 2, 'es-DO'),
    ('PAB', 2, 'es-PA'),
    ('VES', 2, 'es-VE'),
    ('BZD', 2, 'en-BZ'),
    ('GYD', 2, 'en-GY'),
    ('SRD', 2, 'nl-SR'),
    ('TTD', 2, 'en-TT'),
    ('JMD', 2, 'en-JM'),
    ('XCD', 2, 'en-AG'),
    ('HTG', 2, 'fr-HT'),
    ('CUP', 2, 'es-CU'),
    ('BSD', 2, 'en-BS'),
    ('BBD', 2, 'en-BB'),
    ('CHF', 2, 'de-CH'),
    ('DKK', 2, 'da-DK'),
    ('NOK', 2, 'nb-NO'),
    ('SEK', 2, 'sv-SE'),
    ('PLN', 2, 'pl-PL'),
    ('CZK', 2, 'cs-CZ'),
    ('HUF', 2, 'hu-HU'),
    ('RON', 2, 'ro-RO'),
    ('ISK', 0, 'is-IS'),
    ('RSD', 2, 'sr-RS'),
    ('UAH', 2, 'uk-UA'),
    ('TRY', 2, 'tr-TR'),
    ('AUD', 2, 'en-AU'),
    ('NZD', 2, 'en-NZ'),
    ('JPY', 0, 'ja-JP'),
    ('CNY', 2, 'zh-CN'),
    ('INR', 2, 'hi-IN'),
    ('KRW', 0, 'ko-KR'),
    ('SGD', 2, 'en-SG'),
    ('ZAR', 2, 'en-ZA'),
    ('KWD', 3, 'ar-KW'),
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
