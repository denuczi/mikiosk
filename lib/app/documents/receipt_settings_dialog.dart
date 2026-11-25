import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/domain/receipt_preferences.dart';
import '../../l10n/generated/app_localizations.dart';
import '../providers.dart';
import '../widgets/commerce_editor_dialog.dart';
import 'receipt_actions.dart';
import 'receipt_document.dart';
import 'receipt_source.dart';

String receiptPaperLabel(ReceiptPaper paper, AppLocalizations l10n) =>
    switch (paper) {
      ReceiptPaper.thermal58 => '58 mm',
      ReceiptPaper.thermal80 => '80 mm',
      ReceiptPaper.a4 => 'A4',
      ReceiptPaper.letter => l10n.receiptLetter,
      ReceiptPaper.custom => l10n.receiptCustom,
    };

final class ReceiptSettingsDialog extends StatefulWidget {
  const ReceiptSettingsDialog({required this.initial, super.key});
  final ReceiptPreferences initial;
  @override
  State<ReceiptSettingsDialog> createState() => _ReceiptSettingsDialogState();
}

final class _ReceiptSettingsDialogState extends State<ReceiptSettingsDialog> {
  late ReceiptPreferences _settings = widget.initial;
  List<Printer> _printers = const [];
  bool _busy = false, _direct = false, _enumerated = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final info = await Printing.info();
      final printers = info.canListPrinters
          ? await Printing.listPrinters()
          : <Printer>[];
      if (mounted) {
        setState(() {
          _printers = {
            for (final p in printers)
              if (p.isAvailable && p.url.isNotEmpty) p.url: p,
          }.values.toList();
          _direct = info.directPrint && info.canListPrinters;
          _enumerated = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _printers = const [];
          _direct = false;
          _enumerated = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _edit(ReceiptPreferences value) => setState(() {
    _settings = value;
    _error = null;
  });

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appPreferencesControllerProvider);
    try {
      _settings.validate();
    } catch (_) {
      setState(() => _error = l10n.receiptInvalidGeometry);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await controller.update((p) => p.copyWith(receipts: _settings));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = l10n.appSettingsSaveFailure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    final l10n = AppLocalizations.of(context)!;
    final repository = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(storeProfileRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _settings.validate();
      final profile = (await repository.load()).details;
      if (!mounted) return;
      await previewReceipt(
        context,
        ReceiptDocument(
          title: l10n.receiptTest,
          logo: profile.logo,
          characterNote: l10n.pdfCharacterNote,
          blocks: [
            ...receiptIdentity(profile, l10n),
            const ReceiptBlock(''),
            ReceiptBlock(l10n.receiptTest, strong: true, center: true),
            ReceiptBlock(l10n.receiptTestHint),
            ReceiptBlock(
              '${receiptPaperLabel(_settings.paper, l10n)} · ${_settings.paperWidth - 2 * _settings.margin} mm',
            ),
            const ReceiptBlock('0123456789 / ABCDEF'),
            const ReceiptBlock('Café · Açaí · Ñandú'),
            ...receiptFooter(profile, l10n),
          ],
        ),
        _settings,
        direct:
            _direct &&
            _printers.any(
              (p) => _settings.printerUrl.isEmpty
                  ? p.isDefault
                  : p.url == _settings.printerUrl,
            ),
      );
    } catch (_) {
      if (mounted) setState(() => _error = l10n.documentExportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final selected = _settings.printerUrl;
    final missing =
        selected.isNotEmpty && !_printers.any((p) => p.url == selected);
    final autoAvailable =
        _direct &&
        (selected.isEmpty ? _printers.any((p) => p.isDefault) : !missing);
    return CommerceEditorDialog(
      title: l10n.receiptSettings,
      busy: _busy,
      error: _error,
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _test,
          icon: const Icon(Icons.receipt_long_outlined),
          label: Text(l10n.receiptTest),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(l10n.customerSave),
        ),
      ],
      children: [
        Text(l10n.receiptSettingsHint, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 20),
        Text(l10n.receiptPrinter, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        DropdownButton<String>(
          isExpanded: true,
          value: selected,
          onChanged: _busy
              ? null
              : (v) {
                  if (v != null) _edit(_settings.copyWith(printerUrl: v));
                },
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(l10n.receiptDefaultPrinter),
            ),
            if (missing)
              DropdownMenuItem(
                value: selected,
                child: Text(
                  l10n.receiptUnavailable,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            for (final p in _printers)
              DropdownMenuItem(
                value: p.url,
                child: Text(p.name, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
            label: Text(l10n.retry),
          ),
        ),
        if (_enumerated && !autoAvailable)
          Text(l10n.receiptDirectUnavailable, style: theme.textTheme.bodySmall),
        const Divider(height: 32),
        Text(l10n.receiptPaper, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final paper in ReceiptPaper.values)
              ChoiceChip(
                label: Text(receiptPaperLabel(paper, l10n)),
                selected: _settings.paper == paper,
                onSelected: _busy
                    ? null
                    : (_) => _edit(
                        _settings.copyWith(
                          paper: paper,
                          margin: paper == ReceiptPaper.thermal58
                              ? 5
                              : paper == ReceiptPaper.thermal80
                              ? 4
                              : paper == ReceiptPaper.custom
                              ? 4
                              : 10,
                          verticalMargin:
                              paper == ReceiptPaper.a4 ||
                                  paper == ReceiptPaper.letter
                              ? 10
                              : 4,
                        ),
                      ),
              ),
          ],
        ),
        if (_settings.paper == ReceiptPaper.custom) ...[
          const SizedBox(height: 12),
          Text(
            '${l10n.receiptWidth}: ${_settings.width.toStringAsFixed(1)} mm',
          ),
          Slider(
            value: _settings.width,
            min: 48,
            max: 112,
            divisions: 128,
            onChanged: _busy
                ? null
                : (v) => _edit(_settings.copyWith(width: v)),
          ),
        ],
        Text('${l10n.receiptMargin}: ${_settings.margin} mm'),
        Slider(
          value: _settings.margin.toDouble(),
          min: 2,
          max: 15,
          divisions: 13,
          onChanged: _busy
              ? null
              : (v) => _edit(_settings.copyWith(margin: v.round())),
        ),
        Text('${l10n.receiptVerticalMargin}: ${_settings.verticalMargin} mm'),
        Slider(
          value: _settings.verticalMargin.toDouble(),
          min: 2,
          max: 15,
          divisions: 13,
          onChanged: _busy
              ? null
              : (v) => _edit(_settings.copyWith(verticalMargin: v.round())),
        ),
        Text(
          '${l10n.receiptPrintableWidth}: ${(_settings.paperWidth - 2 * _settings.margin).toStringAsFixed(1)} mm',
          style: theme.textTheme.bodySmall,
        ),
        const Divider(height: 32),
        Text(l10n.receiptAfterSale, style: theme.textTheme.titleMedium),
        DropdownButton<ReceiptPrintMode>(
          isExpanded: true,
          value: _settings.mode,
          onChanged: _busy
              ? null
              : (mode) {
                  if (mode != null) _edit(_settings.copyWith(mode: mode));
                },
          items: [
            DropdownMenuItem(
              value: ReceiptPrintMode.manual,
              child: Text(l10n.receiptManual),
            ),
            DropdownMenuItem(
              value: ReceiptPrintMode.automatic,
              enabled: autoAvailable,
              child: Text(l10n.receiptAutomatic),
            ),
            DropdownMenuItem(
              value: ReceiptPrintMode.historyOnly,
              child: Text(l10n.receiptHistoryOnly),
            ),
          ],
        ),
        const Divider(height: 32),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.receiptShowLogo),
          value: _settings.showLogo,
          onChanged: _busy
              ? null
              : (v) => _edit(_settings.copyWith(showLogo: v)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.receiptShowCustomer),
          value: _settings.showCustomer,
          onChanged: _busy
              ? null
              : (v) => _edit(_settings.copyWith(showCustomer: v)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.receiptShowCode),
          subtitle: Text(l10n.receiptScanHint),
          value: _settings.showSaleCode,
          onChanged: _busy
              ? null
              : (v) => _edit(_settings.copyWith(showSaleCode: v)),
        ),
        Text(l10n.pdfCurrentIdentity, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
