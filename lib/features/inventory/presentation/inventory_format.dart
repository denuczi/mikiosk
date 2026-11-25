import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/quantity.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/inventory_history.dart';

String inventoryQuantity(
  BuildContext context,
  int steps,
  QuantityUnit unit, {
  bool compact = false,
}) {
  final display = MoneyDisplay.of(context);
  final absolute = steps.abs();
  final whole = NumberFormat.decimalPattern(display.locale)
      .format(absolute ~/ unit.scale);
  final fraction = unit == QuantityUnit.each
      ? ''
      : (absolute % unit.scale)
            .toString()
            .padLeft(3, '0')
            .replaceFirst(RegExp(r'0+$'), '');
  final l10n = AppLocalizations.of(context)!;
  final suffix = unit == QuantityUnit.each
      ? (compact ? l10n.inventoryUnitShort : l10n.unitEach)
      : unit.symbol;
  return '${steps < 0 ? '−' : ''}$whole${fraction.isEmpty ? '' : '${display.decimalSeparator}$fraction'} $suffix';
}

String inventoryKindLabel(AppLocalizations l10n, InventoryMovementKind kind) =>
    switch (kind) {
      InventoryMovementKind.baseline => l10n.inventoryBaseline,
      InventoryMovementKind.opening => l10n.inventoryOpening,
      InventoryMovementKind.adjustment => l10n.inventoryAdjustment,
      InventoryMovementKind.sale => l10n.inventorySale,
      InventoryMovementKind.receipt => l10n.inventoryReceipt,
      InventoryMovementKind.saleReturn => l10n.returnInventoryKind,
    };
