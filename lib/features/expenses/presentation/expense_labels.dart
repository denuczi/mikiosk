import '../../../l10n/generated/app_localizations.dart';
import '../domain/expense.dart';

String expenseError(AppLocalizations l10n, Object error) =>
    error is ExpenseException
    ? switch (error.reason) {
        ExpenseFailure.invalidInput => l10n.expenseInvalid,
        ExpenseFailure.duplicateCategory => l10n.expenseDuplicateCategory,
        ExpenseFailure.categoryLimit => l10n.expenseCategoryLimit,
        ExpenseFailure.categoryUnavailable => l10n.expenseCategoryUnavailable,
        ExpenseFailure.categoryInUse => l10n.expenseCategoryInUse,
        ExpenseFailure.stale => l10n.expenseStale,
        ExpenseFailure.cashRequired => l10n.expenseCashRequired,
        ExpenseFailure.pendingCheckout => l10n.cashPending,
        ExpenseFailure.insufficientCash => l10n.cashInsufficient,
        ExpenseFailure.cashCapacity => l10n.cashCapacity,
        ExpenseFailure.alreadyReversed => l10n.expenseAlreadyReversed,
        ExpenseFailure.reportingOverflow => l10n.expenseReportingOverflow,
      }
    : l10n.expenseSaveFailed;

String expenseNatureLabel(AppLocalizations l10n, ExpenseNature nature) =>
    switch (nature) {
      ExpenseNature.unclassified => l10n.expenseNatureUnclassified,
      ExpenseNature.operating => l10n.expenseNatureOperating,
      ExpenseNature.inventory => l10n.expenseNatureInventory,
      ExpenseNature.investment => l10n.expenseNatureInvestment,
      ExpenseNature.other => l10n.expenseNatureOther,
    };

String expenseStatusLabel(AppLocalizations l10n, ExpenseStatus status) =>
    switch (status) {
      ExpenseStatus.all => l10n.expenseAll,
      ExpenseStatus.active => l10n.expenseStatusActive,
      ExpenseStatus.reversed => l10n.expenseReversed,
      ExpenseStatus.reversals => l10n.expenseRefunds,
    };

String expenseReadError(AppLocalizations l10n, Object error) =>
    error is ExpenseException
    ? expenseError(l10n, error)
    : l10n.expenseLoadFailed;
