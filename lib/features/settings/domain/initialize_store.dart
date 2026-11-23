// Keep public named constructor parameters while storing dependencies in
// private fields. Initializing formals would expose private parameter names
// to callers outside this library.
// ignore_for_file: prefer_initializing_formals

import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../regional/domain/country_pack.dart';
import 'store_configuration.dart';
import 'store_configuration_repository.dart';

/// Initializes the one supported local store. The repository enforces
/// uniqueness atomically; UI validation is never the only protection.
final class InitializeStore {
  InitializeStore({
    required StoreConfigurationRepository repository,
    required Clock clock,
    required IdGenerator ids,
    required CountryPack countryPack,
  }) : _repository = repository,
       _clock = clock,
       _ids = ids,
       _pack = countryPack;

  final StoreConfigurationRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  final CountryPack _pack;

  Future<void> call(String businessName) async {
    final name = businessName.trim();
    if (name.isEmpty ||
        name.length > 120 ||
        RegExp(r'[\x00-\x1F\x7F]').hasMatch(name)) {
      throw ArgumentError.value(
        businessName,
        'businessName',
        'Must be 1–120 characters',
      );
    }
    final now = _clock.nowUtc().millisecondsSinceEpoch;
    final configuration = StoreConfiguration(
      id: _ids.next(),
      businessName: name,
      countryPackId: _pack.id,
      countryPackVersion: _pack.version,
      currencyCode: _pack.currency.code,
      locale: _pack.locale,
      deviceId: _ids.next(),
      createdAtUtcMs: now,
      updatedAtUtcMs: now,
      rowVersion: 1,
    );
    await _repository.create(configuration);
  }
}
