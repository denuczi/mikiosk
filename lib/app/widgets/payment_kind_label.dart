import '../../l10n/generated/app_localizations.dart';
import '../../features/sales/domain/sale_payments.dart';

String paymentKindLabel(AppLocalizations l10n, PaymentKind kind) =>
    switch (kind) {
      PaymentKind.cash => l10n.paymentCash,
      PaymentKind.debitCard => l10n.paymentDebit,
      PaymentKind.creditCard => l10n.paymentCredit,
      PaymentKind.bankTransfer => l10n.paymentTransfer,
      PaymentKind.digitalWallet => l10n.paymentWallet,
      PaymentKind.other => l10n.paymentOther,
    };
