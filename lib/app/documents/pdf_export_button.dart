import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/presentation/money_display.dart';
import '../../features/settings/domain/store_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../providers.dart';
import 'document_sources.dart';
import 'pdf_document.dart';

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
    setState(() => _busy = true);
    try {
      await initializeDateFormatting(locale);
      if (!mounted) {
        return;
      }
      var all = false;
      var contacts = false;
      final allLabel = widget.allLabel;
      if (allLabel != null) {
        final selected = await showDialog<(bool, bool)>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
              title: Text(l.pdfScope),
              scrollable: true,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.pdfScopeHint),
                  if (widget.customerContacts)
                    CheckboxListTile(
                      value: contacts,
                      onChanged: (value) =>
                          update(() => contacts = value ?? false),
                      title: Text(l.pdfIncludeContacts),
                      subtitle: Text(l.pdfPrivateDocument),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, (false, contacts)),
                    child: Text(l.pdfFiltered),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, (true, contacts)),
                    child: Text(allLabel),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.cancel),
                ),
              ],
            ),
          ),
        );
        if (!mounted || selected == null) {
          return;
        }
        all = selected.$1;
        contacts = selected.$2;
      }
      final container = ProviderScope.containerOf(context, listen: false);
      final db = container.read(appDatabaseProvider);
      final profiles = container.read(storeProfileRepositoryProvider);
      widget.beforeLoad?.call();
      final snapshot = await db.transaction(() async {
        if (!mounted) {
          throw StateError('Export screen closed');
        }
        final sources = DocumentSources(db, l, display, locale);
        final content = await load(sources, all, contacts);
        final profile = (await profiles.load()).details;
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
          logo: profile.logo == null ? null : Uint8List.fromList(profile.logo!),
          receiptFooter: content.receipt
              ? value(StoreProfileField.receiptFooter)
              : '',
        );
      });
      final bytes = await compute(renderPdf, snapshot);
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PdfPreviewDialog(snapshot: snapshot, bytes: bytes),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is PdfLimitException ? l.pdfTooMany : l.pdfFailed,
            ),
          ),
        );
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
        : const Icon(Icons.picture_as_pdf_outlined);
    final action = _busy || !widget.enabled ? null : _export;
    return widget.compact
        ? IconButton(tooltip: l.pdfExport, onPressed: action, icon: icon)
        : OutlinedButton.icon(
            onPressed: action,
            icon: icon,
            label: Text(l.pdfExport),
          );
  }
}

final class _PdfPreviewDialog extends StatefulWidget {
  const _PdfPreviewDialog({required this.snapshot, required this.bytes});
  final PdfSnapshot snapshot;
  final Uint8List bytes;
  @override
  State<_PdfPreviewDialog> createState() => _PdfPreviewDialogState();
}

final class _PdfPreviewDialogState extends State<_PdfPreviewDialog> {
  bool _busy = false;
  String? _message;
  bool _failed = false;
  late final Future<Uint8List> _preview = _firstPage();
  Future<Uint8List> _firstPage() async =>
      (await Printing.raster(widget.bytes, pages: [0], dpi: 96).first).toPng();

  Future<void> _save() async {
    if (_busy) {
      return;
    }
    final l = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _message = null;
    });
    Directory? temporary;
    try {
      final selected = await getSaveLocation(
        suggestedName:
            'mikiosk-${DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())}.pdf',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'PDF', extensions: ['pdf']),
        ],
      );
      if (selected == null || !mounted) {
        return;
      }
      final path = selected.path.toLowerCase().endsWith('.pdf')
          ? selected.path
          : '${selected.path}.pdf';
      final file = File(path);
      if (await file.exists()) {
        if (!mounted) {
          return;
        }
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l.pdfReplaceTitle),
            content: Text(l.pdfReplaceHint),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.pdfReplace),
              ),
            ],
          ),
        );
        if (!mounted || replace != true) {
          return;
        }
      }
      // Write and flush next to the destination before renaming. A failed
      // render or write cannot truncate an existing document.
      temporary = await file.parent.createTemp('.mikiosk-pdf-');
      final staged = await File(
        '${temporary.path}${Platform.pathSeparator}document.pdf',
      ).writeAsBytes(widget.bytes, flush: true);
      await staged.rename(file.path);
      if (mounted) {
        setState(() {
          _failed = false;
          _message = l.pdfSaved;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = l.pdfSaveFailed;
        });
      }
    } finally {
      if (temporary != null) {
        try {
          await temporary.delete(recursive: true);
        } on FileSystemException {
          /* Best effort cleanup. */
        }
      }
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _print() async {
    if (_busy) {
      return;
    }
    final l = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final printed = await Printing.layoutPdf(
        name: 'Mikiosk.pdf',
        format: documentFormat(widget.snapshot.content),
        dynamicLayout: false,
        onLayout: (_) async => widget.bytes,
      );
      if (mounted && printed) {
        setState(() {
          _failed = false;
          _message = l.pdfPrintSent;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = l.pdfPrintFailed;
        });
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
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l.pdfPreview),
        scrollable: true,
        content: SizedBox(
          width: 680,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.snapshot.content.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(l.pdfPreviewHint),
              const SizedBox(height: 12),
              FutureBuilder<Uint8List>(
                future: _preview,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SizedBox(
                      height: 160,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final image = snapshot.data;
                  if (image == null) {
                    return Text(l.pdfPreviewFailed);
                  }
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 520),
                    child: Image.memory(
                      image,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  );
                },
              ),
              if (_message != null) ...[
                const SizedBox(height: 10),
                Text(
                  _message!,
                  style: TextStyle(
                    color: _failed ? Theme.of(context).colorScheme.error : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.close),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _print,
            icon: const Icon(Icons.print_outlined),
            label: Text(l.pdfPrint),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(l.pdfSave),
          ),
        ],
      ),
    );
  }
}
