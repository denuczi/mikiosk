import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../features/access/domain/access_policy.dart';
import '../../core/domain/receipt_preferences.dart';
import '../../core/presentation/money_display.dart';
import '../../features/sales/domain/sales_repository.dart';
import '../../features/customers/domain/customer.dart';
import '../../l10n/generated/app_localizations.dart';
import '../providers.dart';
import 'pdf_export_button.dart';
import 'pdf_export_dialogs.dart';
import 'pdf_font_assets.dart';
import 'receipt_document.dart';
import 'receipt_pdf.dart';
import 'receipt_printer.dart';
import 'receipt_source.dart';
import 'receipt_ledger_source.dart';

final _printer = ReceiptPrinter();

Future<ReceiptPdf> _render(
  ReceiptDocument document,
  ReceiptPreferences settings,
) async {
  final fonts = await loadPdfFonts();
  return compute(
    renderReceipt,
    ReceiptRenderRequest(document, settings, fonts),
  );
}

Future<void> previewReceipt(
  BuildContext context,
  ReceiptDocument document,
  ReceiptPreferences settings, {
  bool direct = false,
}) async {
  final access = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(commercialAccessProvider);
  void authorize() => access.require(AccessAction.printReceipt);
  authorize();
  final l10n = AppLocalizations.of(context)!;
  final pdf = await _render(document, settings);
  if (!context.mounted) return;
  authorize();
  final saved = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PdfPreviewDialog(
      title: document.title,
      pageCount: pdf.pageCount,
      hint: pdf.unsupportedGlyphs ? l10n.pdfCharacterNote : null,
      raster: () async => (await Printing.raster(
        pdf.bytes,
        pages: [0],
        dpi: 120,
      ).first).toPng(),
      rasterPage: (page) async => (await Printing.raster(
        pdf.bytes,
        pages: [page],
        dpi: 120,
      ).first).toPng(),
      save: (context) => savePdfDocument(
        context,
        pdf.bytes,
        access: access,
        action: AccessAction.printReceipt,
        filenamePrefix: 'mikiosk-receipt',
      ),
      printDocument: () async {
        final sent = await _printer.send(
          pdf,
          settings,
          direct: direct,
          authorize: authorize,
        );
        if (direct && !sent) throw StateError('Direct print not confirmed');
        return sent;
      },
    ),
  );
  if (context.mounted && saved != null) {
    await showPdfSavedConfirmation(context, saved);
  }
}

/// Loads the current commercial identity explicitly. The sale itself is already
/// committed and immutable; no checkout or stock operation is repeated here.
Future<ReceiptDocument> loadSaleReceipt(
  BuildContext context,
  RecordedSale sale,
  ReceiptPreferences settings, {
  required bool copy,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(commercialAccessProvider).require(AccessAction.printReceipt);
  final repository = container.read(storeProfileRepositoryProvider);
  final l10n = AppLocalizations.of(context)!;
  final money = MoneyDisplay.of(context);
  final locale = Localizations.localeOf(context).toString();
  await initializeDateFormatting(locale);
  final profile = await repository.load();
  if (profile.storeId != sale.quote.header.storeId) {
    throw StateError('Receipt store mismatch');
  }
  return saleReceipt(
    sale: sale,
    profile: profile.details,
    settings: settings,
    l10n: l10n,
    money: money,
    locale: locale,
    copy: copy,
  );
}

Future<ReceiptDocument> loadReturnReceipt(
  BuildContext context,
  String saleId,
  String returnId,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(commercialAccessProvider).require(AccessAction.printReceipt);
  final profiles = container.read(storeProfileRepositoryProvider);
  final db = container.read(appDatabaseProvider);
  final l10n = AppLocalizations.of(context)!;
  final money = MoneyDisplay.of(context);
  final locale = Localizations.localeOf(context).toString();
  await initializeDateFormatting(locale);
  final profile = await profiles.load();
  return returnReceipt(
    db: db,
    profile: profile,
    saleId: saleId,
    returnId: returnId,
    l10n: l10n,
    money: money,
    locale: locale,
  );
}

Future<ReceiptDocument> loadRepaymentReceipt(
  BuildContext context,
  CustomerAccountEntry entry,
  String customerName,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(commercialAccessProvider).require(AccessAction.printReceipt);
  final profiles = container.read(storeProfileRepositoryProvider);
  final l10n = AppLocalizations.of(context)!;
  final money = MoneyDisplay.of(context);
  final locale = Localizations.localeOf(context).toString();
  await initializeDateFormatting(locale);
  final profile = await profiles.load();
  return repaymentReceipt(
    entry: entry,
    customerName: customerName,
    profile: profile.details,
    l10n: l10n,
    money: money,
    locale: locale,
  );
}

bool _automaticBusy = false;
Future<bool> printCompletedSale(
  BuildContext context,
  RecordedSale sale,
  ReceiptPreferences settings,
) async {
  if (_automaticBusy) return false;
  _automaticBusy = true;
  try {
    final access = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(commercialAccessProvider);
    void authorize() => access.require(AccessAction.printReceipt);
    authorize();
    final document = await loadSaleReceipt(
      context,
      sale,
      settings,
      copy: false,
    );
    final pdf = await _render(document, settings);
    if (!context.mounted) return false;
    return await _printer.send(
      pdf,
      settings,
      direct: true,
      authorize: authorize,
    );
  } finally {
    _automaticBusy = false;
  }
}

/// Shared guarded action for all document sources. Failures remain document
/// errors, not payment failures. The callback snapshots its inputs on demand.
final class ReceiptPreviewButton extends StatefulWidget {
  const ReceiptPreviewButton({
    required this.load,
    this.primary = false,
    super.key,
  });
  final bool primary;
  final Future<ReceiptDocument> Function(BuildContext, ReceiptPreferences) load;

  @override
  State<ReceiptPreviewButton> createState() => _ReceiptPreviewButtonState();
}

final class _ReceiptPreviewButtonState extends State<ReceiptPreviewButton> {
  bool _busy = false;
  Future<void> _open() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final settings = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(appPreferencesControllerProvider).value.receipts;
      final document = await widget.load(context, settings);
      if (mounted) await previewReceipt(context, document, settings);
    } catch (error) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.receiptView),
            content: Text(
              error is ReceiptLimitException
                  ? l10n.receiptLimit
                  : l10n.documentExportFailed,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.close),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final icon = _busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.receipt_long_outlined);
    if (widget.primary) {
      return FilledButton.icon(
        onPressed: _busy ? null : _open,
        icon: icon,
        label: Text(l10n.receiptPrintOrSave),
      );
    }
    return OutlinedButton.icon(
      onPressed: _busy ? null : _open,
      icon: icon,
      label: Text(l10n.receiptView),
    );
  }
}

final class SaleReceiptButton extends StatelessWidget {
  const SaleReceiptButton({
    required this.load,
    this.copy = true,
    this.primary = false,
    super.key,
  });
  final bool primary;
  final Future<RecordedSale?> Function() load;
  final bool copy;

  @override
  Widget build(BuildContext context) => ReceiptPreviewButton(
    key: const Key('sale-receipt'),
    primary: primary,
    load: (context, settings) async {
      final sale = await load();
      if (!context.mounted || sale == null) {
        throw StateError('Sale unavailable');
      }
      return loadSaleReceipt(context, sale, settings, copy: copy);
    },
  );
}

/// Shown after checkout has returned successfully and the cart has been reloaded.
/// Automatic printing never opens a system dialog or retries an uncertain job.
Future<void> offerCompletedSaleReceipt(
  BuildContext context,
  RecordedSale sale,
) async {
  final l10n = AppLocalizations.of(context)!;
  final controller = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appPreferencesControllerProvider);
  final settings = controller.readFailure
      ? const ReceiptPreferences()
      : controller.value.receipts;
  if (settings.mode == ReceiptPrintMode.historyOnly) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.checkoutRegistered)));
    return;
  }
  if (settings.mode == ReceiptPrintMode.automatic) {
    var sent = false;
    try {
      sent = await printCompletedSale(context, sale, settings);
    } catch (_) {
      // The transaction was already committed. Never report a checkout failure.
    }
    if (!context.mounted) return;
    if (!sent) {
      await _showCompletedReceipt(
        context,
        sale,
        copy: true,
        printUnconfirmed: true,
      );
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.pdfPrintSent)));
    return;
  }
  await _showCompletedReceipt(context, sale, copy: false);
}

Future<void> _showCompletedReceipt(
  BuildContext context,
  RecordedSale sale, {
  required bool copy,
  bool printUnconfirmed = false,
}) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        key: const Key('sale-completed-receipt'),
        title: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: theme.colorScheme.primary,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(l10n.checkoutRegistered)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.receiptSaleTotal, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  MoneyDisplay.of(context)
                      .formatWithCode(sale.quote.header.total),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (printUnconfirmed)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.colorScheme.outline),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(l10n.receiptAutomaticUnconfirmed),
                  )
                else
                  Text(l10n.receiptCompletedHint),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            key: const Key('receipt-next-sale'),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.receiptNextSale),
          ),
          SaleReceiptButton(load: () async => sale, copy: copy, primary: true),
        ],
      );
    },
  );
}
