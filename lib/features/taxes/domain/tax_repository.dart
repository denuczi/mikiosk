import 'tax_rule.dart';

abstract interface class TaxRepository {
  Stream<List<TaxRule>> watchRules();

  Future<void> create(
    TaxRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> update(
    TaxRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  });

  Future<void> archive(
    TaxRule rule, {
    required String deviceId,
    required int timestampUtcMs,
  });
}
