import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/barcode_labels.dart';
import 'label_product_selection.dart';

/// Controllers belong to this bounded settings panel, not to catalog rows.
final class LabelPrintSettings extends StatefulWidget {
  const LabelPrintSettings({
    required this.enabled,
    required this.paper,
    required this.width,
    required this.height,
    required this.margin,
    required this.gap,
    required this.first,
    required this.verticalMargin,
    required this.verticalGap,
    required this.showName,
    required this.showStore,
    required this.showPrice,
    required this.showUnit,
    required this.onPaper,
    required this.onDimensions,
    required this.onMargin,
    required this.onGap,
    required this.onFirst,
    required this.onVerticalMargin,
    required this.onVerticalGap,
    required this.onShowName,
    required this.onShowStore,
    required this.onShowPrice,
    required this.onShowUnit,
    super.key,
  });
  final bool enabled, showName, showStore, showPrice, showUnit;
  final LabelPaper paper;
  final String width, height, margin, gap, first, verticalMargin, verticalGap;
  final ValueChanged<LabelPaper> onPaper;
  final void Function(String, String) onDimensions;
  final ValueChanged<String> onMargin,
      onGap,
      onFirst,
      onVerticalMargin,
      onVerticalGap;
  final ValueChanged<bool> onShowName, onShowStore, onShowPrice, onShowUnit;

  @override
  State<LabelPrintSettings> createState() => _LabelPrintSettingsState();
}

final class _LabelPrintSettingsState extends State<LabelPrintSettings> {
  late final _width = TextEditingController(text: widget.width);
  late final _height = TextEditingController(text: widget.height);
  late final _margin = TextEditingController(text: widget.margin);
  late final _gap = TextEditingController(text: widget.gap);
  late final _first = TextEditingController(text: widget.first);
  late final _verticalMargin = TextEditingController(
    text: widget.verticalMargin,
  );
  late final _verticalGap = TextEditingController(text: widget.verticalGap);

  @override
  void dispose() {
    for (final controller in [
      _width,
      _height,
      _margin,
      _gap,
      _first,
      _verticalMargin,
      _verticalGap,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller,
    ValueChanged<String> onChanged, {
    bool integer = false,
  }) => TextField(
    controller: controller,
    enabled: widget.enabled,
    keyboardType: TextInputType.numberWithOptions(decimal: !integer),
    inputFormatters: [
      FilteringTextInputFormatter.allow(
        integer ? RegExp('[0-9]') : RegExp('[0-9,.]'),
      ),
      LengthLimitingTextInputFormatter(6),
    ],
    decoration: InputDecoration(labelText: label),
    onChanged: onChanged,
  );

  Widget _pair(Widget left, Widget right) => LayoutBuilder(
    builder: (context, constraints) =>
        constraints.maxWidth < 300 * MediaQuery.textScalerOf(context).scale(1)
        ? Column(children: [left, const SizedBox(height: 10), right])
        : Row(
            children: [
              Expanded(child: left),
              const SizedBox(width: 10),
              Expanded(child: right),
            ],
          ),
  );

  String _paperName(LabelPaper paper, AppLocalizations l10n) => switch (paper) {
    LabelPaper.a3 => 'A3',
    LabelPaper.a4 => 'A4',
    LabelPaper.a5 => 'A5',
    LabelPaper.a6 => 'A6',
    LabelPaper.letter => l10n.labelsLetter,
    LabelPaper.roll => l10n.labelsRoll,
  };

  Widget _check(String name, bool value, ValueChanged<bool> change) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(name),
        value: value,
        onChanged: widget.enabled ? (value) => change(value ?? false) : null,
        controlAffinity: ListTileControlAffinity.leading,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LabelPanel(
      title: l10n.labelsPrintSettings,
      children: [
        DropdownButtonFormField<LabelPaper>(
          initialValue: widget.paper,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.labelsPaper),
          items: [
            for (final paper in LabelPaper.values)
              DropdownMenuItem(
                value: paper,
                child: Text(_paperName(paper, l10n)),
              ),
          ],
          onChanged: widget.enabled
              ? (value) {
                  if (value != null) widget.onPaper(value);
                }
              : null,
        ),
        const SizedBox(height: 16),
        Text(l10n.labelsSize, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (w, h) in [
              (40, 25),
              (50, 30),
              (60, 40),
              (70, 40),
              (100, 50),
            ])
              ChoiceChip(
                label: Text('$w × $h mm'),
                selected: widget.width == '$w' && widget.height == '$h',
                onSelected: widget.enabled
                    ? (_) {
                        _width.text = '$w';
                        _height.text = '$h';
                        widget.onDimensions(_width.text, _height.text);
                      }
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 10),
        _pair(
          _field(
            l10n.labelsWidth,
            _width,
            (value) => widget.onDimensions(value, _height.text),
          ),
          _field(
            l10n.labelsHeight,
            _height,
            (value) => widget.onDimensions(_width.text, value),
          ),
        ),
        if (widget.paper != LabelPaper.roll) ...[
          const SizedBox(height: 12),
          _pair(
            _field(l10n.labelsMargin, _margin, widget.onMargin),
            _field(
              l10n.labelsVerticalMargin,
              _verticalMargin,
              widget.onVerticalMargin,
            ),
          ),
          const SizedBox(height: 12),
          _pair(
            _field(l10n.labelsGap, _gap, widget.onGap),
            _field(l10n.labelsVerticalGap, _verticalGap, widget.onVerticalGap),
          ),
          const SizedBox(height: 12),
          _field(l10n.labelsFirstSlot, _first, widget.onFirst, integer: true),
          Text(
            l10n.labelsFirstSlotHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 16),
        const Divider(),
        Text(l10n.labelsContent, style: Theme.of(context).textTheme.titleSmall),
        _check(l10n.labelsShowName, widget.showName, widget.onShowName),
        _check(l10n.labelsShowStore, widget.showStore, widget.onShowStore),
        _check(l10n.labelsShowPrice, widget.showPrice, widget.onShowPrice),
        _check(l10n.labelsShowUnit, widget.showUnit, widget.onShowUnit),
        if (widget.showPrice)
          Text(
            l10n.labelsPriceHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const SizedBox(height: 8),
        Text(
          l10n.labelsPrintScale,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
