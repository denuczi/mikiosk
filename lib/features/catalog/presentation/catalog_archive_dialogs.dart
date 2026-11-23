import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Confirmation is deliberately separate from persistence. Closing the dialog
/// never changes the database, and destructive commands run exactly once.
Future<bool> confirmProductArchive(
  BuildContext context,
  String productName,
) async {
  final l10n = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.deleteProduct),
          content: Text(l10n.deleteProductConfirm(productName)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('confirm-product-archive'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.deleteProduct),
            ),
          ],
        ),
      ) ??
      false;
}

/// Explicit bulk reassignment is different from removing an empty category.
Future<bool> confirmCategoryArchive(
  BuildContext context,
  String categoryName,
  int linkedProducts,
) async {
  final l10n = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.deleteCategory),
          content: Text(
            linkedProducts == 0
                ? l10n.deleteEmptyCategoryConfirm(categoryName)
                : l10n.deleteCategoryWithProducts(categoryName, linkedProducts),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('confirm-category-archive'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                linkedProducts == 0
                    ? l10n.deleteCategory
                    : l10n.unassignAndDeleteCategory,
              ),
            ),
          ],
        ),
      ) ??
      false;
}

/// A barcode reclaimed by another product must not be silently overwritten.
Future<bool> confirmRestoreWithoutBarcode(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.barcodeAlreadyReused),
          content: Text(l10n.restoreWithoutBarcodeHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('restore-without-barcode'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.restoreWithoutBarcode),
            ),
          ],
        ),
      ) ??
      false;
}
