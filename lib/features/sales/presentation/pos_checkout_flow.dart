import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/widgets/owner_approval_dialog.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../access/domain/access_policy.dart';
import '../domain/sales_repository.dart';
import 'widgets/checkout_dialog.dart';

typedef PosCheckoutResult = ({bool registered, RecordedSale? sale});

/// The durable repository remains authoritative. An existing locked draft
/// enters recovery without the preflight for a new sale.
Future<bool> admitPosCheckout({
  required bool recovery,
  required bool Function() isCurrent,
  required Future<CashAccess> Function() readCash,
}) async {
  if (!isCurrent()) return false;
  if (recovery) return true;
  final access = await readCash();
  return isCurrent() &&
      access.openCurrency == access.baseCurrency &&
      access.pendingReturnSaleId == null &&
      !access.pendingCheckout;
}

/// Coordinates the checkout route, not payment persistence or finalization.
/// The caller owns the busy gate, draft reload and receipt presentation.
Future<PosCheckoutResult> openPosCheckoutDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String storeId,
  required bool recovery,
  required bool hasManualDiscounts,
  required bool canProposeDiscount,
  required bool Function() isActive,
}) async {
  const PosCheckoutResult cancelled = (registered: false, sale: null);
  if (!context.mounted || !isActive()) return cancelled;
  final scope = ref.read(commercialAccessProvider);
  bool current() =>
      context.mounted &&
      isActive() &&
      identical(ref.read(commercialAccessProvider), scope) &&
      scope.allows(AccessAction.sell);
  if (!current()) return cancelled;
  if (!recovery && hasManualDiscounts && !canProposeDiscount) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.accessDiscountBlocked),
      ),
    );
    return cancelled;
  }
  final admitted = await admitPosCheckout(
    recovery: recovery,
    isCurrent: current,
    readCash: () => ref.refresh(cashAccessProvider.future),
  );
  if (!context.mounted || !admitted || !current()) return cancelled;
  final sales = ref.read(salesRepositoryProvider);
  final checkout = ref.read(checkoutRepositoryProvider);
  final customers = ref.read(customerRepositoryProvider);
  final approvalPrompt = scope.canRequest(AccessAction.manualDiscount)
      ? ownerApprovalPrompt(
          context,
          scope,
          ref.read(ownerApprovalControllerProvider),
        )
      : null;
  RecordedSale? completed;
  final registered =
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => CheckoutDialog(
          storeId: storeId,
          sales: sales,
          checkout: checkout,
          customers: customers,
          discountApprovalPrompt: approvalPrompt,
          onCompleted: (sale) => completed = sale,
        ),
      ) ==
      true;
  return (registered: registered, sale: completed);
}
