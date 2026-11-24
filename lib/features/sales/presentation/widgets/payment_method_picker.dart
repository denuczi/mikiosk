import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/sale_payments.dart';
import 'payment_kind_label.dart';

/// Reflows naturally at narrow widths and large accessibility text sizes.
final class PaymentMethodPicker extends StatelessWidget {
  const PaymentMethodPicker({
    required this.selected,
    required this.allowCash,
    required this.enabled,
    required this.onSelected,
    super.key,
  });

  final PaymentKind selected;
  final bool allowCash;
  final bool enabled;
  final ValueChanged<PaymentKind> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final kind in PaymentKind.values)
          if (allowCash || kind != PaymentKind.cash)
            ChoiceChip(
              key: ValueKey('payment-method-${kind.name}'),
              selected: selected == kind,
              selectedColor: colors.primary,
              checkmarkColor: colors.onPrimary,
              labelStyle: TextStyle(
                color: selected == kind ? colors.onPrimary : colors.onSurface,
              ),
              side: BorderSide(color: colors.outlineVariant),
              avatar: Icon(
                _icon(kind),
                size: 18,
                color: selected == kind ? colors.onPrimary : colors.onSurface,
              ),
              label: Text(paymentKindLabel(l10n, kind)),
              onSelected: enabled ? (_) => onSelected(kind) : null,
            ),
      ],
    );
  }

  IconData _icon(PaymentKind kind) => switch (kind) {
    PaymentKind.cash => Icons.payments_outlined,
    PaymentKind.debitCard || PaymentKind.creditCard => Icons.credit_card,
    PaymentKind.bankTransfer => Icons.swap_horiz,
    PaymentKind.digitalWallet => Icons.account_balance_wallet_outlined,
    PaymentKind.other => Icons.more_horiz,
  };
}
