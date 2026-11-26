import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../app/documents/barcode_label_source.dart';
import '../../../app/documents/barcode_labels_pdf.dart';
import '../../../app/documents/pdf_export_button.dart';
import '../../../app/documents/pdf_export_dialogs.dart';
import '../../../app/documents/pdf_font_assets.dart';
import '../../../app/providers.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../access/domain/access_policy.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/barcode_labels.dart';
import '../domain/catalog_models.dart';
import 'widgets/label_print_settings.dart';
import 'widgets/label_product_selection.dart';

final class BarcodeLabelsViewState {
  String _search = '';
  int _offset = 0;
  LabelPaper _paper = LabelPaper.a4;
  String _width = '70', _height = '40', _margin = '8', _gap = '3', _first = '1';
  String _verticalMargin = '8', _verticalGap = '3';
  bool _showName = true,
      _showStore = false,
      _showPrice = false,
      _showUnit = false;
}

/// Independent print job. No cart, checkout or inventory mutation is involved.
final class BarcodeLabelsScreen extends ConsumerStatefulWidget {
  const BarcodeLabelsScreen({required this.store, this.viewState, super.key});
  final StoreConfiguration store;
  final BarcodeLabelsViewState? viewState;

  @override
  ConsumerState<BarcodeLabelsScreen> createState() =>
      _BarcodeLabelsScreenState();
}

final class _BarcodeLabelsScreenState
    extends ConsumerState<BarcodeLabelsScreen> {
  static const _pageSize = 30;
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int _offset = 0;
  final _selected = <String, LabelSelection>{};
  bool _busy = false;
  String? _error;
  LabelPaper _paper = LabelPaper.a4;
  String _width = '70', _height = '40', _margin = '8', _gap = '3', _first = '1';
  String _verticalMargin = '8', _verticalGap = '3';
  bool _showName = true,
      _showStore = false,
      _showPrice = false,
      _showUnit = false;

  @override
  void initState() {
    super.initState();
    final state = widget.viewState;
    if (state == null) return;
    _search.text = state._search;
    _query = state._search.trim();
    _offset = state._offset;
    _paper = state._paper;
    _width = state._width;
    _height = state._height;
    _margin = state._margin;
    _gap = state._gap;
    _first = state._first;
    _verticalMargin = state._verticalMargin;
    _verticalGap = state._verticalGap;
    _showName = state._showName;
    _showStore = state._showStore;
    _showPrice = state._showPrice;
    _showUnit = state._showUnit;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final state = widget.viewState;
    if (state != null) {
      state._search = _search.text;
      state._offset = _search.text.trim() == _query ? _offset : 0;
      state._paper = _paper;
      state._width = _width;
      state._height = _height;
      state._margin = _margin;
      state._gap = _gap;
      state._first = _first;
      state._verticalMargin = _verticalMargin;
      state._verticalGap = _verticalGap;
      state._showName = _showName;
      state._showStore = _showStore;
      state._showPrice = _showPrice;
      state._showUnit = _showUnit;
    }
    _search.dispose();
    super.dispose();
  }

  int get _total => _selected.values.fold(0, (sum, row) => sum + row.copies);
  int get _missing =>
      _selected.values.where((row) => row.item.barcode == null).length;

  double _number(String raw) => double.parse(raw.trim().replaceAll(',', '.'));
  BarcodeLabelLayout? get _layout {
    try {
      return BarcodeLabelLayout(
        paper: _paper,
        width: _number(_width),
        height: _number(_height),
        margin: _paper == LabelPaper.roll ? 0 : _number(_margin),
        gap: _paper == LabelPaper.roll ? 0 : _number(_gap),
        verticalMargin: _paper == LabelPaper.roll
            ? 0
            : _number(_verticalMargin),
        verticalGap: _paper == LabelPaper.roll ? 0 : _number(_verticalGap),
        firstSlot: _paper == LabelPaper.roll ? 1 : int.parse(_first),
      );
    } on FormatException {
      return null;
    }
  }

  int? get _pages {
    try {
      return _layout?.pages(_total);
    } on FormatException {
      return null;
    }
  }

  void _change(VoidCallback callback) => setState(() {
    callback();
    _error = null;
  });

  void _searchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) {
        return;
      }
      _change(() {
        _query = value.trim();
        _offset = 0;
      });
    });
  }

  void _add(CatalogItem item) {
    if (_selected.containsKey(item.id)) {
      return;
    }
    if (_selected.length >= maxLabelProducts || _total >= maxLabelCopies) {
      setState(() => _error = AppLocalizations.of(context)!.labelsLimit);
      return;
    }
    _change(() => _selected[item.id] = LabelSelection(item, 1));
  }

  void _copies(LabelSelection row, int count) {
    if (count < 1 ||
        count > maxLabelCopies ||
        _total - row.copies + count > maxLabelCopies) {
      setState(() => _error = AppLocalizations.of(context)!.labelsLimit);
      return;
    }
    _change(() => _selected[row.item.id] = LabelSelection(row.item, count));
  }

  void _refreshSelection(List<CatalogItem> items) {
    for (final item in items) {
      final old = _selected[item.id];
      if (old != null) {
        _selected[item.id] = LabelSelection(item, old.copies);
      }
    }
  }

  Future<void> _generate() async {
    if (_busy || _selected.isEmpty) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final repo = ref.read(
      barcodeLabelRepositoryProvider(widget.store.currencyEpoch),
    );
    final ids = _selected.keys.toList(growable: false);
    _change(() => _busy = true);
    try {
      final items = await repo.generateMissingLabelCodes(
        ids,
        deviceId: widget.store.deviceId,
        timestampUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
      );
      if (!mounted) {
        return;
      }
      _change(() => _refreshSelection(items));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.labelsCodesSaved)));
    } catch (_) {
      if (mounted) {
        setState(() => _error = l10n.labelsCatalogChanged);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _preview() async {
    final layout = _layout;
    if (_busy || layout == null || _pages == null || _missing != 0) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final display = MoneyDisplay.of(context);
    final selection = {
      for (final row in _selected.values) row.item.id: row.copies,
    };
    final repository = ref.read(
      barcodeLabelRepositoryProvider(widget.store.currencyEpoch),
    );
    final database = ref.read(appDatabaseProvider);
    final profiles = ref.read(storeProfileRepositoryProvider);
    final access = ref.read(commercialAccessProvider);
    _change(() => _busy = true);
    try {
      final entries = await loadBarcodeLabelEntries(
        database: database,
        access: access,
        repository: repository,
        profiles: profiles,
        selection: selection,
        l10n: l10n,
        display: display,
        showStore: _showStore,
        showName: _showName,
        showPrice: _showPrice,
        showUnit: _showUnit,
      );
      if (!mounted) {
        return;
      }
      final fonts = await loadPdfFonts();
      if (!mounted) {
        return;
      }
      final job = BarcodeLabelJob(layout, entries, fonts);
      final pdf = await compute(renderBarcodeLabels, job);
      if (!mounted) {
        return;
      }
      access.require(AccessAction.manageCatalog);
      final notes = [
        l10n.labelsPrintScale,
        if (pdf.shortenedNames) l10n.labelsShortened,
        if (pdf.unsupportedGlyphs) l10n.labelsUnsupportedGlyphs,
      ].join('\n');
      Future<Uint8List> rasterPage(int page) async => (await Printing.raster(
        pdf.bytes,
        pages: [page],
        dpi: 120,
      ).first).toPng();
      final saved = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PdfPreviewDialog(
          title: l10n.labelsTitle,
          raster: () => rasterPage(0),
          rasterPage: rasterPage,
          pageCount: job.pageCount,
          hint: notes,
          save: (context) => savePdfDocument(
            context,
            pdf.bytes,
            access: access,
            action: AccessAction.manageCatalog,
            filenamePrefix: 'mikiosk-labels',
          ),
          printDocument: () {
            access.require(AccessAction.manageCatalog);
            return Printing.layoutPdf(
              name: 'Mikiosk-labels.pdf',
              format: labelPageFormat(layout),
              dynamicLayout: false,
              forceCustomPrintPaper: layout.paper == LabelPaper.roll,
              onLayout: (_) {
                access.require(AccessAction.manageCatalog);
                return pdf.bytes;
              },
            );
          },
        ),
      );
      if (mounted && saved != null) {
        await showPdfSavedConfirmation(context, saved);
      }
    } on BarcodeLabelSourceException catch (error) {
      if (mounted) {
        final message = switch (error.failure) {
          BarcodeLabelSourceFailure.missingCode => l10n.labelsMissingNow,
          BarcodeLabelSourceFailure.pricing => l10n.labelsPriceFailed,
        };
        setState(() => _error = '$message ${error.productName}');
      }
    } on CatalogException {
      if (mounted) {
        setState(() => _error = l10n.labelsCatalogChanged);
      }
    } on BarcodeLabelRenderException catch (error) {
      if (mounted) {
        setState(
          () => _error = '${l10n.labelsDoesNotFit} ${error.productName}',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = l10n.labelsPreviewFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _catalog(AppLocalizations l10n) {
    final page = ref.watch(
      catalogPageProvider(
        CatalogPageQuery(
          scope: CatalogPageScope.active,
          search: _query,
          offset: _offset,
          limit: _pageSize,
        ),
      ),
    );
    return LabelPanel(
      title: l10n.labelsFindProducts,
      children: [
        TextField(
          controller: _search,
          enabled: !_busy,
          inputFormatters: [LengthLimitingTextInputFormatter(120)],
          onChanged: _searchChanged,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l10n.searchProducts,
          ),
        ),
        const SizedBox(height: 8),
        page.when(
          loading: () => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => Text(l10n.labelsCatalogChanged),
          data: (result) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (result.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.labelsNoProducts),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 330),
                child: ListView.builder(
                  key: const PageStorageKey<String>('labels-catalog-scroll'),
                  primary: false,
                  shrinkWrap: true,
                  itemCount: result.items.length,
                  itemBuilder: (context, index) {
                    final item = result.items[index];
                    final chosen = _selected.containsKey(item.id);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        item.barcode ?? l10n.labelsMissingCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: chosen ? l10n.labelsSelected : l10n.labelsAdd,
                        onPressed: _busy || chosen ? null : () => _add(item),
                        icon: Icon(
                          chosen
                              ? Icons.check_circle_outline
                              : Icons.add_circle_outline,
                        ),
                      ),
                      onTap: _busy || chosen ? null : () => _add(item),
                    );
                  },
                ),
              ),
              if (result.items.isEmpty && _offset > 0)
                TextButton(
                  onPressed: _busy ? null : () => _change(() => _offset = 0),
                  child: Text(l10n.labelsFirstPage),
                ),
              CatalogPager(
                offset: _offset,
                limit: _pageSize,
                total: result.total,
                onPrevious: () {
                  if (!_busy) _change(() => _offset -= _pageSize);
                },
                onNext: () {
                  if (!_busy) _change(() => _offset += _pageSize);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _selection(AppLocalizations l10n) => LabelPanel(
    title: l10n.labelsSelected,
    children: [
      LabelProductSelection(
        rows: _selected.values.toList(growable: false),
        enabled: !_busy,
        onCopies: _copies,
        onRemove: (row) => _change(() => _selected.remove(row.item.id)),
      ),
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Text(l10n.labelsCount(_selected.length, _total)),
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: _busy ? null : () => _change(_selected.clear),
              child: Text(l10n.labelsClear),
            ),
          if (_missing > 0)
            OutlinedButton.icon(
              onPressed: _busy ? null : _generate,
              icon: const Icon(Icons.barcode_reader),
              label: Text(l10n.labelsGenerateMissing),
            ),
        ],
      ),
    ],
  );

  Widget _settings() => LabelPrintSettings(
    enabled: !_busy,
    paper: _paper,
    width: _width,
    height: _height,
    margin: _margin,
    gap: _gap,
    first: _first,
    verticalMargin: _verticalMargin,
    verticalGap: _verticalGap,
    showName: _showName,
    showStore: _showStore,
    showPrice: _showPrice,
    showUnit: _showUnit,
    onPaper: (value) => _change(() => _paper = value),
    onDimensions: (w, h) => _change(() {
      _width = w;
      _height = h;
    }),
    onMargin: (value) => _change(() => _margin = value),
    onGap: (value) => _change(() => _gap = value),
    onVerticalMargin: (value) => _change(() => _verticalMargin = value),
    onVerticalGap: (value) => _change(() => _verticalGap = value),
    onFirst: (value) => _change(() => _first = value),
    onShowName: (value) => _change(() => _showName = value),
    onShowStore: (value) => _change(() => _showStore = value),
    onShowPrice: (value) => _change(() => _showPrice = value),
    onShowUnit: (value) => _change(() => _showUnit = value),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final layout = _layout;
    final pages = _pages;
    final catalog = _catalog(l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            key: const PageStorageKey<String>('labels-page-scroll'),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.labelsTitle,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      l10n.labelsDescription,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final selection = _selection(l10n);
                        final settings = _settings();
                        if (constraints.maxWidth <
                            880 * MediaQuery.textScalerOf(context).scale(1)) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              catalog,
                              const SizedBox(height: 16),
                              selection,
                              const SizedBox(height: 16),
                              settings,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                children: [
                                  catalog,
                                  const SizedBox(height: 16),
                                  selection,
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(flex: 5, child: settings),
                          ],
                        );
                      },
                    ),
                    if (_error case final error?) ...[
                      const SizedBox(height: 12),
                      SelectableText(
                        error,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_busy) const LinearProgressIndicator(),
        ColoredBox(
          color: theme.colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  layout == null || (_total > 0 && pages == null)
                      ? l10n.labelsInvalidLayout
                      : l10n.labelsLayoutSummary(layout.capacity, pages ?? 0),
                ),
                FilledButton.icon(
                  key: const Key('labels-preview'),
                  onPressed: !_busy && pages != null && _missing == 0
                      ? _preview
                      : null,
                  icon: const Icon(Icons.preview_outlined),
                  label: Text(l10n.pdfPreview),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
