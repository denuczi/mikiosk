import 'promotion_rule.dart';

abstract interface class PromotionRepository {
  Stream<List<PromotionRule>> watchRules();

  Future<void> create(
    PromotionRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> update(
    PromotionRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> archive(
    PromotionRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  });
}
