import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../core/presentation/currency_name.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../regional/domain/country_pack.dart';
import '../domain/store_currency_change.dart';

final class StoreCurrencyChangeDialog extends StatefulWidget {
  const StoreCurrencyChangeDialog({
    required this.current,
    required this.packs,
    required this.repository,
    super.key,
  });
  final CountryPack current;
  final List<CountryPack> packs;
  final StoreCurrencyChangeRepository repository;

  @override
  State<StoreCurrencyChangeDialog> createState() =>
      _StoreCurrencyChangeDialogState();
}

final class _StoreCurrencyChangeDialogState
    extends State<StoreCurrencyChangeDialog> {
  final _rate = TextEditingController();
  CountryPack? _target;
  CurrencyChangePreview? _preview;
  bool _nominal = false;
  bool _confirmed = false;
  bool _busy = false;
  String? _error;
  List<String> _blockedSamples = const [];

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _resetPreview() {
    _preview = null;
    _confirmed = false;
    _error = null;
    _blockedSamples = const [];
  }

  String _message(AppLocalizations l10n, CurrencyChangeFailure reason) =>
      switch (reason) {
        CurrencyChangeFailure.openCashSession => l10n.cashCloseBeforeCurrency,
        CurrencyChangeFailure.pendingCheckout => l10n.currencyChangePending,
        CurrencyChangeFailure.drafts => l10n.currencyChangeDrafts,
        CurrencyChangeFailure.debt => l10n.currencyChangeDebt,
        CurrencyChangeFailure.stale => l10n.currencyChangeStale,
        CurrencyChangeFailure.invalidAmounts => l10n.currencyChangeAmounts,
        CurrencyChangeFailure.zeroPrice => l10n.currencyChangeZeroPrice,
        CurrencyChangeFailure.zeroCost => l10n.currencyChangeZeroCost,
        CurrencyChangeFailure.zeroMinimum => l10n.currencyChangeZeroMinimum,
        CurrencyChangeFailure.zeroDiscount => l10n.currencyChangeZeroDiscount,
      };

  void _showFailure(AppLocalizations l10n, CurrencyChangeException error) {
    _resetPreview();
    final record = error.recordName;
    _error =
        _message(l10n, error.reason) +
        (record == null ? '' : ' — $record') +
        (error.affectedCount > 1
            ? ' (${l10n.currencyChangeAffected}: ${error.affectedCount})'
            : '');
    _blockedSamples = error.sampleNames;
  }

  Future<void> _review() async {
    final target = _target;
    if (_busy || target == null) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final CurrencyConversionRate rate;
    try {
      rate = CurrencyConversionRate(
        _nominal ? '1' : _rate.text,
        nominal: _nominal,
      );
    } on FormatException {
      setState(() => _error = l10n.currencyChangeRateInvalid);
      return;
    }
    setState(() {
      _resetPreview();
      _busy = true;
    });
    try {
      final preview = await widget.repository.preview(target, rate);
      if (preview.source != widget.current.currency) {
        throw const CurrencyChangeException(CurrencyChangeFailure.stale);
      }
      if (mounted) {
        setState(() => _preview = preview);
      }
    } on CurrencyChangeException catch (error) {
      if (mounted) {
        setState(() => _showFailure(l10n, error));
      }
    } on Object {
      if (mounted) {
        setState(() => _error = l10n.currencyChangeFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _apply() async {
    final preview = _preview;
    if (_busy || !_confirmed || preview == null) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.apply(preview);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on CurrencyChangeException catch (error) {
      if (mounted) {
        setState(() => _showFailure(l10n, error));
      }
    } on Object {
      if (mounted) {
        setState(() {
          _resetPreview();
          _error = l10n.currencyChangeFailed;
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
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final display = MoneyDisplay.of(context);
    final preview = _preview;
    final source = widget.current.currency.code;
    final target = _target?.currency.code;
    return CommerceEditorDialog(
      title: l10n.currencyChangeTitle,
      maxWidth: 680,
      busy: _busy,
      error: _error,
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        if (preview == null)
          FilledButton(
            key: const Key('currency-review'),
            onPressed: _busy || target == null ? null : _review,
            child: Text(_busy ? l10n.loading : l10n.currencyChangeReview),
          )
        else
          FilledButton(
            key: const Key('currency-apply'),
            onPressed: _busy || !_confirmed ? null : _apply,
            child: Text(_busy ? l10n.saving : l10n.currencyChangeApply),
          ),
      ],
      children: [
        Text(l10n.currencyChangeIntro, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 18),
        Text(
          '${l10n.moneyCurrency}: $source · ${currencyName(l10n, source)}',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<CountryPack>(
          key: const Key('currency-target'),
          initialValue: _target,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.currencyChangeTarget),
          items: [
            for (final pack in widget.packs.where(
              (p) => p.currency.code != source,
            ))
              DropdownMenuItem(
                value: pack,
                child: Text(
                  '${pack.currency.code} · ${currencyName(l10n, pack.currency.code)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: _busy
              ? null
              : (value) => setState(() {
                  _target = value;
                  _resetPreview();
                }),
        ),
        const SizedBox(height: 12),
        SwitchListTile.adaptive(
          key: const Key('currency-nominal'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.currencyChangeNominal),
          subtitle: Text(l10n.currencyChangeNominalHint),
          value: _nominal,
          onChanged: _busy
              ? null
              : (value) => setState(() {
                  _nominal = value;
                  _resetPreview();
                }),
        ),
        if (!_nominal && target != null) ...[
          const SizedBox(height: 12),
          Text(l10n.currencyChangeRateLabel, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Text('1 $source = … $target'),
          const SizedBox(height: 6),
          TextField(
            key: const Key('currency-rate'),
            controller: _rate,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: '0.000000',
              suffixText: target,
            ),
            onChanged: (_) => setState(_resetPreview),
          ),
        ],
        const SizedBox(height: 16),
        Text(l10n.currencyChangeRequirements, style: theme.textTheme.bodySmall),
        if (_blockedSamples.length > 1) ...[
          const SizedBox(height: 12),
          Text(
            l10n.currencyChangeBlockedSamples,
            style: theme.textTheme.labelLarge,
          ),
          for (final name in _blockedSamples) Text(name),
        ],
        if (preview != null) ...[
          const Divider(height: 32),
          Text(l10n.currencyChangeReview, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('1 $source = ${preview.rate.decimal} $target'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              Text('${l10n.productsSection}: ${preview.products}'),
              Text('${l10n.promotionsTitle}: ${preview.promotions}'),
              Text('${l10n.customersTitle}: ${preview.customers}'),
            ],
          ),
          const SizedBox(height: 12),
          if (preview.samples.isNotEmpty)
            Text(l10n.currencyChangeSamples, style: theme.textTheme.labelLarge),
          for (final sample in preview.samples) ...[
            const Divider(height: 20),
            Text(sample.name, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              '${l10n.sellingPrice}: ${display.formatWithCode(sample.before)} → ${display.formatWithCode(sample.after)}',
            ),
            if (sample.costBefore case final cost?)
              Text(
                '${l10n.productCostOptional}: ${display.formatWithCode(cost)} → ${display.formatWithCode(sample.costAfter!)}',
              ),
          ],
          if (preview.zeroAmounts > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${l10n.currencyChangeZero}: ${preview.zeroAmounts}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          CheckboxListTile(
            key: const Key('currency-confirm'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _confirmed,
            title: Text(l10n.currencyChangeConfirm),
            onChanged: _busy
                ? null
                : (value) => setState(() => _confirmed = value ?? false),
          ),
        ],
      ],
    );
  }
}
