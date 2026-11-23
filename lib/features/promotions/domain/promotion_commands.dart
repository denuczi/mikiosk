import '../../../core/domain/clock.dart';
import '../../../core/domain/id_generator.dart';
import '../../../core/domain/money.dart';
import 'promotion_repository.dart';
import 'promotion_rule.dart';

final class PromotionCommands {
  // Preserve a public named-argument API without exposing private dependencies.
  const PromotionCommands({
    required PromotionRepository repository,
    required Clock clock,
    required IdGenerator ids,
    required Currency currency,
    required String deviceId,
  }) : this._(repository, clock, ids, currency, deviceId);

  const PromotionCommands._(
    this._repository,
    this._clock,
    this._ids,
    this._currency,
    this._deviceId,
  );

  final PromotionRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  final Currency _currency;
  final String _deviceId;

  Future<void> create(PromotionInput input) => _repository.create(
    validatePromotion(
      input,
      id: _ids.next(),
      currency: _currency,
      rowVersion: 1,
    ),
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
  );

  Future<void> update(PromotionRule previous, PromotionInput input) =>
      _repository.update(
        validatePromotion(
          input,
          id: previous.id,
          currency: _currency,
          rowVersion: previous.rowVersion,
        ),
        deviceId: _deviceId,
        timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
      );

  Future<void> archive(PromotionRule rule) => _repository.archive(
    rule,
    deviceId: _deviceId,
    timestampUtcMs: _clock.nowUtc().millisecondsSinceEpoch,
  );
}
