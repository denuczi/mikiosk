import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/core/domain/clock.dart';
import 'package:kiosk_pos/core/domain/id_generator.dart';
import 'package:kiosk_pos/features/regional/domain/country_pack.dart';
import 'package:kiosk_pos/features/settings/domain/initialize_store.dart';
import 'package:kiosk_pos/features/settings/domain/store_configuration.dart';
import 'package:kiosk_pos/features/settings/domain/store_configuration_repository.dart';

final class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 21, 12);
}

final class SequenceIds implements IdGenerator {
  int count = 0;
  @override
  String next() => 'generated-${++count}';
}

final class InMemoryRepository implements StoreConfigurationRepository {
  StoreConfiguration? configuration;
  int writes = 0;

  @override
  Future<StoreConfiguration?> load() async => configuration;

  @override
  Future<void> create(StoreConfiguration value) async {
    if (configuration != null) throw StateError('Already initialized');
    writes++;
    configuration = value;
  }
}

void main() {
  final pack = CountryPack.fromJson({
    'schemaVersion': 1,
    'id': 'generic',
    'version': 1,
    'locale': 'en',
    'currency': <String, Object?>{'code': 'USD', 'fractionDigits': 2},
    'receipt': <String, Object?>{'fiscalMode': 'non_fiscal'},
    'taxes': <Object?>[],
    'cashRoundingMinorUnits': 1,
  });

  test('creates one config with deterministic origin metadata', () async {
    final repo = InMemoryRepository();
    final useCase = InitializeStore(
      repository: repo,
      clock: FixedClock(),
      ids: SequenceIds(),
      countryPack: pack,
    );
    await useCase('  Corner kiosk  ');
    expect(repo.writes, 1);
    expect(repo.configuration!.businessName, 'Corner kiosk');
    expect(repo.configuration!.countryPackVersion, 1);
    expect(
      repo.configuration!.createdAtUtcMs,
      DateTime.utc(2026, 11, 21, 12).millisecondsSinceEpoch,
    );
    expect(repo.configuration!.deviceId, 'generated-2');
  });

  test('invalid input is rejected before persistence', () async {
    final repo = InMemoryRepository();
    final useCase = InitializeStore(
      repository: repo,
      clock: FixedClock(),
      ids: SequenceIds(),
      countryPack: pack,
    );
    await expectLater(useCase('  '), throwsArgumentError);
    await expectLater(useCase('X' * 121), throwsArgumentError);
    expect(repo.writes, 0);
  });

  test('reinitialization does not replace a previous store', () async {
    final repo = InMemoryRepository();
    final useCase = InitializeStore(
      repository: repo,
      clock: FixedClock(),
      ids: SequenceIds(),
      countryPack: pack,
    );
    await useCase('First store');
    await expectLater(useCase('Second store'), throwsStateError);
    expect(repo.configuration!.businessName, 'First store');
  });
}
