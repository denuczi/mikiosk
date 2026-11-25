import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/commerce_editor_dialog.dart';

/// Choosing a scope does not start an export until explicitly confirmed.
final class PdfScopeDialog extends StatefulWidget {
  const PdfScopeDialog({
    required this.allLabel,
    required this.customerContacts,
    this.chooseFormat = false,
    super.key,
  });
  final String? allLabel;
  final bool chooseFormat;
  final bool customerContacts;

  @override
  State<PdfScopeDialog> createState() => _PdfScopeDialogState();
}

final class _PdfScopeDialogState extends State<PdfScopeDialog> {
  bool _all = false;
  bool? _contacts;
  // Explicit choices survive format switches. Excel contact lists default to
  // including contact fields, while PDF preserves the existing privacy default.
  bool get _includeContacts => _contacts ?? _xlsx;
  bool _xlsx = false;

  Widget _option(bool all, String label, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    final selected = _all == all;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
    );
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? colors.surfaceContainerHigh : colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key(all ? 'pdf-scope-all' : 'pdf-scope-filtered'),
          onTap: () => setState(() => _all = all),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, color: colors.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        dialogTheme: theme.dialogTheme.copyWith(
          backgroundColor: theme.colorScheme.surface,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      child: CommerceEditorDialog(
        title: l.pdfScope,
        busy: false,
        maxWidth: 480,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('pdf-scope-confirm'),
            onPressed: () => Navigator.of(context).pop(
              widget.chooseFormat
                  ? (_all, widget.customerContacts && _includeContacts, _xlsx)
                  : (_all, widget.customerContacts && _includeContacts),
            ),
            child: Text(_xlsx ? l.xlsxSave : l.pdfContinue),
          ),
        ],
        children: [
          Text(l.pdfScopeHint, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          if (widget.chooseFormat) ...[
            Text(l.documentFormat, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('PDF'),
                  selected: !_xlsx,
                  onSelected: (_) => setState(() => _xlsx = false),
                ),
                ChoiceChip(
                  label: const Text('Excel (.xlsx)'),
                  selected: _xlsx,
                  onSelected: (_) => setState(() => _xlsx = true),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (widget.allLabel != null) ...[
            _option(false, l.pdfFiltered, Icons.filter_list),
            const SizedBox(height: 8),
            _option(true, widget.allLabel!, Icons.list_alt_outlined),
          ],
          if (widget.customerContacts) ...[
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _includeContacts,
              onChanged: (value) => setState(() => _contacts = value ?? false),
              title: Text(l.pdfIncludeContacts),
              subtitle: Text(l.pdfPrivateDocument),
            ),
          ],
        ],
      ),
    );
  }
}

/// A preview only returns a path when the document has actually been written.
/// A cancelled save, failed save, or print request never closes the preview.
final class PdfPreviewDialog extends StatefulWidget {
  const PdfPreviewDialog({
    required this.title,
    required this.raster,
    required this.save,
    required this.printDocument,
    this.pageCount = 1,
    this.rasterPage,
    this.hint,
    super.key,
  }) : assert(pageCount > 0),
       assert(pageCount == 1 || rasterPage != null);
  final String title;
  final Future<Uint8List> Function() raster;
  final int pageCount;
  final Future<Uint8List> Function(int page)? rasterPage;
  final String? hint;
  final Future<String?> Function(BuildContext context) save;
  final Future<bool> Function() printDocument;

  @override
  State<PdfPreviewDialog> createState() => _PdfPreviewDialogState();
}

final class _PdfPreviewDialogState extends State<PdfPreviewDialog> {
  bool _busy = false;
  bool _failed = false;
  String? _message;
  double _zoom = 1;
  int _page = 0;
  bool _rasterBusy = true;
  Uint8List? _rasterBytes;
  late Future<Uint8List?> _preview;

  @override
  void initState() {
    super.initState();
    _preview = _loadPage(0);
  }

  Future<Uint8List?> _loadPage(int page) async {
    try {
      final bytes = await Future<Uint8List>.sync(
        () => widget.rasterPage?.call(page) ?? widget.raster(),
      );
      if (mounted) {
        _rasterBytes = bytes;
      }
      return bytes;
    } catch (_) {
      // A page can fail before the rebuilt FutureBuilder subscribes to it.
      // Return its unavailable state instead of an unhandled async error.
      return null;
    } finally {
      if (mounted) {
        setState(() => _rasterBusy = false);
      }
    }
  }

  void _evictPage() {
    final bytes = _rasterBytes;
    _rasterBytes = null;
    if (bytes != null) {
      unawaited(MemoryImage(bytes).evict());
    }
  }

  void _selectPage(int page) {
    if (_busy || _rasterBusy || page < 0 || page >= widget.pageCount) {
      return;
    }
    _evictPage();
    setState(() {
      _page = page;
      _rasterBusy = true;
      _preview = _loadPage(page);
    });
  }

  @override
  void dispose() {
    _evictPage();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) {
      return;
    }
    final l = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? path;
    try {
      path = await widget.save(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = l.pdfSaveFailed;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
    if (mounted && path != null) {
      Navigator.of(context).pop(path);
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
      final sent = await widget.printDocument();
      if (mounted && sent) {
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

  Widget _header(AppLocalizations l) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.pdfPreview,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(widget.title, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          IconButton(
            tooltip: l.close,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _paper(AppLocalizations l) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.brightness == Brightness.dark
          ? const Color(0xFF101111)
          : const Color(0xFFE7E9E6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final paperWidth = constraints.maxWidth * _zoom;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (widget.pageCount > 1)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: const Key('pdf-preview-previous'),
                            tooltip: l.catalogPreviousPage,
                            onPressed: _busy || _rasterBusy || _page == 0
                                ? null
                                : () => _selectPage(_page - 1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text(l.catalogPageLabel(_page + 1, widget.pageCount)),
                          IconButton(
                            key: const Key('pdf-preview-next'),
                            tooltip: l.catalogNextPage,
                            onPressed:
                                _busy ||
                                    _rasterBusy ||
                                    _page + 1 >= widget.pageCount
                                ? null
                                : () => _selectPage(_page + 1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      )
                    else
                      Text(
                        widget.rasterPage == null
                            ? l.pdfFirstPage
                            : l.catalogPageLabel(1, 1),
                        style: theme.textTheme.labelMedium,
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l.pdfZoomOut,
                          onPressed: _zoom <= 1
                              ? null
                              : () => setState(() => _zoom = 1),
                          icon: const Icon(Icons.zoom_out),
                        ),
                        Text('${(_zoom * 100).round()}%'),
                        IconButton(
                          tooltip: l.pdfZoomIn,
                          onPressed: _zoom >= 1.5
                              ? null
                              : () => setState(() => _zoom = 1.5),
                          icon: const Icon(Icons.zoom_in),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FutureBuilder<Uint8List?>(
                  future: _preview,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const SizedBox(
                        height: 160,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final bytes = snapshot.data;
                    if (bytes == null) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l.pdfPreviewFailed),
                      );
                    }
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: paperWidth,
                        child: ColoredBox(
                          color: Colors.white,
                          child: Image.memory(
                            bytes,
                            fit: BoxFit.fitWidth,
                            gaplessPlayback: false,
                            errorBuilder: (context, error, stack) => Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                l.pdfPreviewFailed,
                                style: const TextStyle(color: Colors.black),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _footer(AppLocalizations l) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.hint ?? l.pdfPreviewHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _failed ? Icons.error_outline : Icons.check_circle_outline,
                  size: 18,
                  color: _failed
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurface,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _failed
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: Text(l.close),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _print,
                icon: const Icon(Icons.print_outlined),
                label: Text(l.pdfPrint),
              ),
              FilledButton.icon(
                key: const Key('pdf-preview-save'),
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(l.pdfSave),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 1040,
          height: 780,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxHeight < 480 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20;
              final header = _header(l);
              final paper = _paper(l);
              final footer = _footer(l);
              if (compact) {
                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      const Divider(height: 1),
                      paper,
                      const Divider(height: 1),
                      footer,
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const Divider(height: 1),
                  Expanded(child: SingleChildScrollView(child: paper)),
                  const Divider(height: 1),
                  footer,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Feedback belongs to the originating screen, not to the removed preview.
/// A snackbar underneath an existing detail dialog would not be visible.
Future<void> showPdfSavedConfirmation(
  BuildContext context,
  String path, {
  String? title,
}) async {
  final l = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final fileName = path.split(RegExp(r'[/\\]')).last;
  if (messenger != null && ModalRoute.of(context)?.opaque != false) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title ?? l.pdfSaved),
                    Text(
                      fileName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (context) => CommerceEditorDialog(
      title: title ?? l.pdfSaved,
      busy: false,
      maxWidth: 440,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.close),
        ),
      ],
      children: [SelectableText(path)],
    ),
  );
}
