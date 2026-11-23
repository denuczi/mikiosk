import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import 'tax_repository.dart';
import 'tax_rule.dart';

/// Coordinates validation and writes without importing Flutter or SQLite.
final class TaxCommands {
  const TaxCommands({
    required TaxRepository repository,
    required Clock clock,
    required IdGenerator ids,
    required String deviceId,
  }) : this._(repository, clock, ids, deviceId);

  const TaxCommands._(this._repository, this._clock, this._ids, this._deviceId);

  final TaxRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  final String _deviceId;

  Future<void> create(TaxInput input) => _repository.create(
    validateTax(input, id: _ids.next(), rowVersion: 1),
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
  );

  Future<void> update(TaxRule previous, TaxInput input) => _repository.update(
    validateTax(input, id: previous.id, rowVersion: previous.rowVersion),
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
  );

  Future<void> archive(TaxRule rule) => _repository.archive(
    rule,
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
  );
}
