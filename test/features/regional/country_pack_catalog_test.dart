import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/features/settings/domain/store_configuration.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';

void main() {
  final generic = CountryPack(
    id: 'generic',
    version: 1,
    locale: 'en',
    currency: Currency('USD', 2),
    cashRoundingMinorUnits: 1,
    fiscalMode: 'non_fiscal',
  );
  final catalog = CountryPackCatalog(generic);

  test('legacy stores retain the exact USD pack', () {
    expect(catalog.resolve('generic', 1, 'USD'), same(generic));
    expect(() => catalog.resolve('generic', 1, 'ARS'), throwsStateError);
    expect(() => catalog.resolve('generic', 2, 'USD'), throwsStateError);
    expect(() => catalog.resolve('unknown', 1, 'USD'), throwsStateError);
  });

  test(
    'regional profiles preserve precision without implicit fiscal rules',
    () {
      expect(catalog.packs.length, 51);
      expect(catalog.packs.map((p) => p.currency.code).toSet().length, 51);
      for (final code in [
        'ARS',
        'PEN',
        'EUR',
        'PYG',
        'CLP',
        'JPY',
        'ISK',
        'KWD',
        'CRC',
      ]) {
        final pack = catalog.resolve('currency-${code.toLowerCase()}', 1, code);
        expect(
          pack.currency.fractionDigits,
          ['PYG', 'CLP', 'JPY', 'ISK'].contains(code)
              ? 0
              : (code == 'KWD' ? 3 : 2),
        );
        expect(pack.fiscalMode, 'non_fiscal');
        expect(pack.cashRoundingMinorUnits, 1);
      }
    },
  );
  test(
    'composition resolves saved currency independently of language',
    () async {
      final container = ProviderContainer(
        overrides: [
          countryPackCatalogProvider.overrideWithValue(catalog),
          storeConfigurationProvider.overrideWith(
            (ref) async => StoreConfiguration(
              id: 'store-1',
              businessName: 'Test shop',
              countryPackId: 'currency-pyg',
              countryPackVersion: 1,
              currencyCode: 'PYG',
              locale: 'en',
              deviceId: 'device-1',
              createdAtUtcMs: 1,
              updatedAtUtcMs: 1,
              rowVersion: 1,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(storeConfigurationProvider.future);
      expect(container.read(countryPackProvider).currency, Currency('PYG', 0));
    },
  );
}
