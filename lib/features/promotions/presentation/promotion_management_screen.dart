import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/pos_theme.dart';
import '../../../app/providers.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../sales/domain/price_calculation.dart';
import '../domain/promotion_rule.dart';

/// Administrative workspace. Rules are persisted but no fiscal tax or
/// completed sale is produced by this screen.
final class PromotionManagementScreen extends ConsumerWidget {
  const PromotionManagementScreen({super.key});

  Future<void> _edit(BuildContext context, [PromotionRule? previous]) async {
    await showDialog<void>(
      context: context,
      builder: (context) => PromotionEditorDialog(existing: previous),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    PromotionRule rule,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.promoDelete),
        content: Text(l10n.promoDeleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.promoDelete),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) {
      return;
    }
    try {
      await (await ref.read(promotionCommandsProvider.future)).archive(rule);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.promoDeleted)));
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.promoFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final rules = ref.watch(promotionRulesProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.promotionsTitle,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l10n.promoOneRulePolicy,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              FilledButton.icon(
                key: const Key('promotion-add'),
                onPressed: () => _edit(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.newPromotion),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            l10n.promotionsHint,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Expanded(
            child: rules.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text(l10n.promoFailed)),
              data: (items) => items.isEmpty
                  ? Center(child: Text(l10n.promoEmpty))
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final rule = items[index];
                        final display = MoneyDisplay.of(context);
                        final rate = rule.kind == PromotionKind.percentage
                            ? '${DiscountRate(rule.value).toDecimalString().replaceAll('.', display.decimalSeparator)}%'
                            : display.format(Money(rule.value, rule.currency));
                        final scope = switch (rule.scope) {
                          PromotionScope.order => l10n.promoOrder,
                          PromotionScope.category => l10n.promoCategory,
                          PromotionScope.product => l10n.promoProduct,
                        };
                        return Card(
                          margin: EdgeInsets.zero,
                          color: Theme.of(context).colorScheme.surface,
                          elevation: 0,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.local_offer_outlined,
                                  color: PosPalette.ink,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rule.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$rate · $scope · ${rule.code ?? l10n.promoAutomatic}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        rule.active
                                            ? l10n.promoRuleActive
                                            : l10n.promoRuleInactive,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  key: Key('promotion-edit-${rule.id}'),
                                  tooltip: l10n.edit,
                                  onPressed: () => _edit(context, rule),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  key: Key('promotion-delete-${rule.id}'),
                                  tooltip: l10n.promoDelete,
                                  onPressed: () => _delete(context, ref, rule),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

final class PromotionEditorDialog extends ConsumerStatefulWidget {
  const PromotionEditorDialog({super.key, this.existing});
  final PromotionRule? existing;

  @override
  ConsumerState<PromotionEditorDialog> createState() =>
      _PromotionEditorDialogState();
}

final class _PromotionEditorDialogState
    extends ConsumerState<PromotionEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _value;
  late final TextEditingController _minimum;
  late final TextEditingController _start;
  late final TextEditingController _end;
  late PromotionScope _scope;
  late PromotionKind _kind;
  String? _targetId;
  String? _targetName;
  late bool _active;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rule = widget.existing;
    _scope = rule?.scope ?? PromotionScope.order;
    _kind = rule?.kind ?? PromotionKind.percentage;
    _targetId = rule?.targetId;
    _active = rule?.active ?? true;
    _name = TextEditingController(text: rule?.name ?? '');
    _code = TextEditingController(text: rule?.code ?? '');
    _value = TextEditingController(
      text: rule == null
          ? ''
          : (rule.kind == PromotionKind.percentage
                ? DiscountRate(rule.value).toDecimalString()
                : Money(rule.value, rule.currency).toDecimalString()),
    );
    _minimum = TextEditingController(
      text: rule == null
          ? '0'
          : Money(rule.minimumSubtotalMinor, rule.currency).toDecimalString(),
    );
    _start = TextEditingController(text: _dateString(rule?.startsAtUtcMs));
    _end = TextEditingController(
      text: rule?.endsAtUtcMs == null
          ? ''
          : _dateString(rule!.endsAtUtcMs! - Duration.millisecondsPerDay),
    );
  }

  String _dateString(int? time) => time == null
      ? ''
      : DateTime.fromMillisecondsSinceEpoch(
          time,
          isUtc: true,
        ).toIso8601String().substring(0, 10);

  @override
  void dispose() {
    for (final controller in [_name, _code, _value, _minimum, _start, _end]) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _parseDate(String raw, {bool end = false}) {
    final input = raw.trim();
    if (input.isEmpty) {
      return null;
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(input)) {
      throw const FormatException('Expected an ISO date');
    }
    final parts = input.split('-').map(int.parse).toList();
    final date = DateTime.utc(parts[0], parts[1], parts[2]);
    if (date.year != parts[0] ||
        date.month != parts[1] ||
        date.day != parts[2]) {
      throw const FormatException('Invalid calendar date');
    }
    return date.add(Duration(days: end ? 1 : 0)).millisecondsSinceEpoch;
  }

  Future<void> _pickTarget() async {
    if (_scope == PromotionScope.category) {
      List<ProductCategory> categories;
      try {
        categories = await ref.read(catalogCategoriesProvider.future);
      } on Object {
        if (mounted) {
          setState(
            () => _error = AppLocalizations.of(context)!.catalogLoadFailed,
          );
        }
        return;
      }
      if (!mounted) {
        return;
      }
      final selection = await showDialog<CategorySelection>(
        context: context,
        builder: (context) => CategoryPickerDialog(
          categories: categories,
          selectedCategoryId: _targetId,
          forProduct: true,
        ),
      );
      if (mounted && selection != null) {
        setState(() {
          _targetId = selection.categoryId;
          _targetName = categories
              .where((item) => item.id == _targetId)
              .map((item) => item.name)
              .firstOrNull;
        });
      }
    } else if (_scope == PromotionScope.product) {
      final selected = await showDialog<CatalogItem>(
        context: context,
        builder: (context) => const _PromotionProductPicker(),
      );
      if (mounted && selected != null) {
        setState(() {
          _targetId = selected.id;
          _targetName = selected.name;
        });
      }
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final money = MoneyDisplay.of(context);
    final currency = ref.read(countryPackProvider).currency;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final value = _kind == PromotionKind.percentage
          ? DiscountRate.parse(_value.text).basisPoints
          : Money.fromDecimal(
              money.canonicalPrice(_value.text, currency),
              currency,
            ).minorUnits;
      final minimum = Money.fromDecimal(
        money.canonicalPrice(_minimum.text, currency),
        currency,
      ).minorUnits;
      final input = PromotionInput(
        name: _name.text,
        scope: _scope,
        targetId: _targetId,
        kind: _kind,
        value: value,
        code: _code.text,
        minimumSubtotalMinor: minimum,
        active: _active,
        startsAtUtcMs: _parseDate(_start.text),
        endsAtUtcMs: _parseDate(_end.text, end: true),
      );
      final commands = await ref.read(promotionCommandsProvider.future);
      if (widget.existing case final previous?) {
        await commands.update(previous, input);
      } else {
        await commands.create(input);
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
    } on PromotionException catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error.reason) {
            PromotionFailure.duplicateCode => l10n.promoCodeInUse,
            PromotionFailure.invalidTarget => l10n.promoTargetMissing,
            _ => l10n.promoValidationError,
          },
        );
      }
    } on Object {
      if (mounted) {
        setState(() => _error = l10n.promoValidationError);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 535, maxHeight: 750),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null
                    ? l10n.newPromotion
                    : l10n.editPromotion,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              TextField(
                key: const Key('promo-name'),
                controller: _name,
                decoration: InputDecoration(labelText: l10n.promotionName),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('promo-code'),
                controller: _code,
                decoration: InputDecoration(
                  labelText: l10n.couponCodeOptional,
                  helperText: l10n.promoCodeHint,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PromotionScope>(
                initialValue: _scope,
                decoration: InputDecoration(labelText: l10n.promoScope),
                items: [
                  DropdownMenuItem(
                    value: PromotionScope.order,
                    child: Text(l10n.promoOrder),
                  ),
                  DropdownMenuItem(
                    value: PromotionScope.category,
                    child: Text(l10n.promoCategory),
                  ),
                  DropdownMenuItem(
                    value: PromotionScope.product,
                    child: Text(l10n.promoProduct),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _scope = value;
                      _targetId = null;
                      _targetName = null;
                    });
                  }
                },
              ),
              if (_scope != PromotionScope.order) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('promo-target'),
                  onPressed: _pickTarget,
                  icon: const Icon(Icons.search),
                  label: Text(
                    _targetId == null
                        ? l10n.promoChooseTarget
                        : (_targetName == null
                              ? l10n.promoTargetConfigured
                              : l10n.promoSelectedTarget(_targetName!)),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<PromotionKind>(
                initialValue: _kind,
                decoration: InputDecoration(labelText: l10n.promoKind),
                items: [
                  DropdownMenuItem(
                    value: PromotionKind.percentage,
                    child: Text(l10n.promoPercentage),
                  ),
                  DropdownMenuItem(
                    value: PromotionKind.fixed,
                    child: Text(l10n.promoFixed),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _kind = value;
                      _value.clear();
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('promo-value'),
                controller: _value,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.promoValue,
                  suffixText: _kind == PromotionKind.percentage ? '%' : null,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _minimum,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l10n.promoMinimum),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.promoValidity,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _start,
                decoration: InputDecoration(labelText: l10n.promoStartUtc),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _end,
                decoration: InputDecoration(labelText: l10n.promoEndUtc),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _active,
                title: Text(l10n.promoActive),
                onChanged: (value) => setState(() => _active = value),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  FilledButton(
                    key: const Key('promo-save'),
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.promoSave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Product selection is bounded to SQLite pages, not the entire product list.
final class _PromotionProductPicker extends ConsumerStatefulWidget {
  const _PromotionProductPicker();
  @override
  ConsumerState<_PromotionProductPicker> createState() =>
      _PromotionProductPickerState();
}

final class _PromotionProductPickerState
    extends ConsumerState<_PromotionProductPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int _offset = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final page = ref.watch(
      catalogPageProvider(
        CatalogPageQuery(
          scope: CatalogPageScope.live,
          search: _query,
          offset: _offset,
          limit: 40,
        ),
      ),
    );
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 490, maxHeight: 570),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                l10n.promoSelectProduct,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  labelText: l10n.promoSearchProducts,
                ),
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 150), () {
                    if (mounted) {
                      setState(() {
                        _query = value.trim();
                        _offset = 0;
                      });
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: page.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(child: Text(l10n.catalogLoadFailed)),
                  data: (result) => result.items.isEmpty
                      ? Center(child: Text(l10n.promoNoMatch))
                      : ListView.builder(
                          itemCount: result.items.length,
                          itemBuilder: (context, index) {
                            final item = result.items[index];
                            return ListTile(
                              title: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => Navigator.of(context).pop(item),
                            );
                          },
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: l10n.catalogPreviousPage,
                    onPressed: _offset == 0
                        ? null
                        : () => setState(() => _offset -= 40),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: l10n.catalogNextPage,
                    onPressed:
                        page.value == null || _offset + 40 >= page.value!.total
                        ? null
                        : () => setState(() => _offset += 40),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
