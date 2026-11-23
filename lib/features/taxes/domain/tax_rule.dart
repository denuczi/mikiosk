/// Draft tax settings. No tax may affect a sale until a separately audited
/// calculation and jurisdiction-specific integration is implemented.
enum TaxScope { order, category, product }

enum TaxMode { included, added }

enum TaxFailure { invalidName, invalidRate, invalidTarget, staleRecord }

final class TaxException implements Exception {
  const TaxException(this.reason);
  final TaxFailure reason;
}

final class TaxInput {
  const TaxInput({
    required this.name,
    required this.scope,
    required this.mode,
    required this.rateBasisPoints,
    this.targetId,
    this.active = true,
  });

  final String name;
  final TaxScope scope;
  final String? targetId;
  final TaxMode mode;

  /// 100 basis points represent 1%, without binary floating-point arithmetic.
  final int rateBasisPoints;
  final bool active;
}

final class TaxRule {
  const TaxRule({
    required this.id,
    required this.name,
    required this.scope,
    required this.mode,
    required this.rateBasisPoints,
    required this.active,
    required this.rowVersion,
    this.targetId,
  });

  final String id;
  final String name;
  final TaxScope scope;
  final TaxMode mode;
  final String? targetId;
  final int rateBasisPoints;
  final bool active;
  final int rowVersion;
}

TaxRule validateTax(
  TaxInput input, {
  required String id,
  required int rowVersion,
}) {
  final name = input.name.trim();
  if (name.isEmpty ||
      name.length > 120 ||
      RegExp(r'[\x00-\x1f\x7f]').hasMatch(name)) {
    throw const TaxException(TaxFailure.invalidName);
  }
  if (input.rateBasisPoints < 0 || input.rateBasisPoints > 10000) {
    throw const TaxException(TaxFailure.invalidRate);
  }
  if (input.scope == TaxScope.order && input.targetId != null ||
      input.scope != TaxScope.order &&
          (input.targetId == null || input.targetId!.trim().isEmpty)) {
    throw const TaxException(TaxFailure.invalidTarget);
  }
  return TaxRule(
    id: id,
    name: name,
    scope: input.scope,
    mode: input.mode,
    targetId: input.targetId,
    rateBasisPoints: input.rateBasisPoints,
    active: input.active,
    rowVersion: rowVersion,
  );
}
