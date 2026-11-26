import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../features/access/domain/access_policy.dart';
import '../../features/access/domain/commercial_access.dart';
import '../../core/domain/quantity.dart';
import '../../core/presentation/money_display.dart';
import '../../core/presentation/quantity_unit_label.dart';
import '../../features/settings/domain/store_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../providers.dart';
import 'document_sources.dart';
import 'pdf_document.dart';
import 'xlsx_document.dart';
import 'pdf_export_dialogs.dart';
import '../widgets/commerce_editor_dialog.dart';
import 'pdf_font_assets.dart';

/// Reusable desktop export action. Data is captured in a single read
/// transaction; rendering, preview and file selection happen afterwards.
final class PdfExportButton extends StatefulWidget {
  const PdfExportButton({
    required this.load,
    this.allLabel,
    this.enabled = true,
    this.compact = false,
    this.customerContacts = false,
    this.beforeLoad,
    this.action = AccessAction.exportBulkData,
    super.key,
  });
  final Future<PdfContent> Function(
    DocumentSources sources,
    bool all,
    bool contacts,
  )
  load;
  final String? allLabel;
  final VoidCallback? beforeLoad;
  final AccessAction action;
  final bool enabled, compact, customerContacts;
  @override
  State<PdfExportButton> createState() => _PdfExportButtonState();
}

final class _PdfExportButtonState extends State<PdfExportButton> {
  bool _busy = false;
  Future<void> _export() async {
    if (_busy || !widget.enabled) {
      return;
    }
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final display = MoneyDisplay.of(context);
    final load = widget.load;
    final action = widget.action;
    setState(() => _busy = true);
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final access = container.read(commercialAccessProvider);
      void checkActive() {
        if (!mounted) {
          throw StateError('Export screen closed');
        }
        access.require(action);
      }

      checkActive();
      await initializeDateFormatting(locale);
      if (!mounted) {
        return;
      }
      final selection = await showDialog<(bool, bool, bool)>(
        context: context,
        builder: (_) => PdfScopeDialog(
          allLabel: widget.allLabel,
          customerContacts: widget.customerContacts,
          chooseFormat: true,
        ),
      );
      if (!mounted || selection == null) {
        return;
      }
      final (all, contacts, xlsx) = selection;
      access.require(action);
      final db = container.read(appDatabaseProvider);
      final profiles = container.read(storeProfileRepositoryProvider);
      widget.beforeLoad?.call();
      final snapshot = await db.transaction(() async {
        checkActive();
        final sources = DocumentSources(
          db,
          l,
          display,
          locale,
          access: access,
          checkActive: checkActive,
        );
        final content = await load(sources, all, contacts);
        checkActive();
        final profile = (await profiles.load()).details;
        checkActive();
        String value(StoreProfileField field) => profile[field];
        final name = value(StoreProfileField.businessName);
        final address = [
          for (final field in [
            StoreProfileField.address,
            StoreProfileField.city,
            StoreProfileField.region,
            StoreProfileField.postalCode,
            StoreProfileField.country,
          ])
            if (value(field).isNotEmpty) value(field),
        ].join(', ');
        final identity = [
          if (value(StoreProfileField.legalName).isNotEmpty &&
              value(StoreProfileField.legalName) != name)
            value(StoreProfileField.legalName),
          if (value(StoreProfileField.taxId).isNotEmpty)
            '${l.storeProfileTaxId}: ${value(StoreProfileField.taxId)}',
          if (address.isNotEmpty) address,
          for (final field in [
            StoreProfileField.phone,
            StoreProfileField.email,
            StoreProfileField.website,
          ])
            if (value(field).isNotEmpty) value(field),
        ];
        return PdfSnapshot(
          content: content,
          businessName: name,
          identity: identity,
          generated:
              '${l.pdfGenerated}: ${DateFormat.yMMMd(locale).add_jm().format(DateTime.now())}',
          pageLabel: l.pdfPage,
          emptyLabel: l.reportNoData,
          characterNote: l.pdfCharacterNote,
          logo: xlsx || profile.logo == null
              ? null
              : Uint8List.fromList(profile.logo!),
          receiptFooter: content.receipt
              ? value(StoreProfileField.receiptFooter)
              : '',
        );
      });
      checkActive();
      if (xlsx) {
        final bytes = await compute(
          renderXlsx,
          XlsxRequest(
            snapshot,
            summary: l.xlsxSummary,
            currency: l.expenseCurrency,
            unit: l.xlsxUnit,
            unknown: l.xlsxUnknown,
            unitLabels: {
              for (final unit in QuantityUnit.values)
                unit: quantityUnitLabel(unit, l),
            },
          ),
        );
        if (!mounted) {
          return;
        }
        access.require(action);
        final path = await savePdfDocument(
          context,
          bytes,
          access: access,
          action: action,
          xlsx: true,
        );
        if (mounted && path != null) {
          await showPdfSavedConfirmation(context, path, title: l.xlsxSaved);
        }
        return;
      }
      final fonts = await loadPdfFonts();
      if (!mounted) {
        return;
      }
      checkActive();
      final bytes = await compute(renderPdf, PdfRenderRequest(snapshot, fonts));
      if (!mounted) {
        return;
      }
      access.require(action);
      final savedPath = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PdfPreviewDialog(
          title: snapshot.content.title,
          raster: () async => (await Printing.raster(
            bytes,
            pages: [0],
            dpi: 120,
          ).first).toPng(),
          save: (context) {
            access.require(action);
            return savePdfDocument(
              context,
              bytes,
              access: access,
              action: action,
            );
          },
          printDocument: () {
            access.require(action);
            return Printing.layoutPdf(
              name: 'Mikiosk.pdf',
              format: documentFormat(snapshot.content),
              dynamicLayout: false,
              onLayout: (_) async {
                access.require(action);
                return bytes;
              },
            );
          },
        ),
      );
      if (!mounted || savedPath == null) {
        return;
      }
      await showPdfSavedConfirmation(context, savedPath);
    } catch (error) {
      if (mounted) {
        final message = error is CommercialAccessDenied
            ? l.accessOperationDenied
            : error is XlsxPrecisionException
            ? l.xlsxPrecision
            : error is PdfLimitException
            ? l.pdfTooMany
            : l.documentExportFailed;
        if (ModalRoute.of(context)?.opaque == false) {
          await showDialog<void>(
            context: context,
            builder: (context) => CommerceEditorDialog(
              title: l.documentExport,
              busy: false,
              maxWidth: 440,
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.close),
                ),
              ],
              children: [Text(message)],
            ),
          );
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final icon = _busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.file_download_outlined);
    final action = _busy || !widget.enabled ? null : _export;
    return widget.compact
        ? IconButton(tooltip: l.documentExport, onPressed: action, icon: icon)
        : OutlinedButton.icon(
            onPressed: action,
            icon: icon,
            label: Text(l.documentExport),
          );
  }
}

/// Saving and printing always use the same bytes that were previewed.
Future<String?> savePdfDocument(
  BuildContext context,
  Uint8List bytes, {
  required CommercialAccess access,
  required AccessAction action,
  bool xlsx = false,
  String filenamePrefix = 'mikiosk',
}) async {
  access.require(action);
  final extension = xlsx ? "xlsx" : "pdf";
  final l = AppLocalizations.of(context)!;
  final selected = await getSaveLocation(
    suggestedName:
        '$filenamePrefix-${DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())}.$extension',
    acceptedTypeGroups: [
      XTypeGroup(label: xlsx ? 'Excel' : 'PDF', extensions: [extension]),
    ],
  );
  if (selected == null || !context.mounted) {
    return null;
  }
  access.require(action);
  final path = selected.path.toLowerCase().endsWith('.$extension')
      ? selected.path
      : '${selected.path}.$extension';
  final file = File(path);
  if (await file.exists()) {
    if (!context.mounted) {
      return null;
    }
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => CommerceEditorDialog(
        title: xlsx ? l.xlsxReplaceTitle : l.pdfReplaceTitle,
        busy: false,
        maxWidth: 440,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.pdfReplace),
          ),
        ],
        children: [Text(l.pdfReplaceHint)],
      ),
    );
    if (!context.mounted || replace != true) {
      return null;
    }
  }
  if (!context.mounted) {
    return null;
  }
  final temporary = await file.parent.createTemp('.mikiosk-pdf-');
  try {
    if (!context.mounted) return null;
    access.require(action);
    // Only report success once the destination has been written and renamed.
    final staged = await File(
      '${temporary.path}${Platform.pathSeparator}document.$extension',
    ).writeAsBytes(bytes, flush: true);
    if (!context.mounted) return null;
    access.require(action);
    await staged.rename(file.path);
    return file.path;
  } finally {
    try {
      await temporary.delete(recursive: true);
    } on FileSystemException {
      // Best effort cleanup; the successful rename is not undone.
    }
  }
}
