import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Submits a code only; eligibility and pricing are verified by the domain.
final class CouponDialog extends StatefulWidget {
  const CouponDialog({super.key});

  @override
  State<CouponDialog> createState() => _CouponDialogState();
}

final class _CouponDialogState extends State<CouponDialog> {
  final _code = TextEditingController();
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _apply() {
    final normalized = _code.text.trim().toUpperCase();
    if (normalized.isNotEmpty) {
      Navigator.of(context).pop(normalized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.promoApplyCoupon),
      content: SizedBox(
        width: 340,
        child: TextField(
          key: const Key('coupon-code-input'),
          autofocus: true,
          controller: _code,
          maxLength: 32,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _apply(),
          decoration: InputDecoration(labelText: l10n.promoCodeEntry),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('coupon-submit'),
          onPressed: _apply,
          child: Text(l10n.promoApply),
        ),
      ],
    );
  }
}
