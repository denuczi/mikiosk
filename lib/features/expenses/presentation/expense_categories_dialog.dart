import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/expense.dart';
import 'expense_labels.dart';

enum _CategoryAction { edit, archive, delete }

final class ExpenseCategoriesDialog extends StatefulWidget {
  const ExpenseCategoriesDialog({
    required this.repository,
    required this.categories,
    super.key,
  });
  final ExpenseRepository repository;
  final List<ExpenseCategory> categories;
  @override
  State<ExpenseCategoriesDialog> createState() =>
      _ExpenseCategoriesDialogState();
}

final class _ExpenseCategoriesDialogState
    extends State<ExpenseCategoriesDialog> {
  final _name = TextEditingController();
  late List<ExpenseCategory> _categories = widget.categories;
  ExpenseNature _nature = ExpenseNature.unclassified;
  String _search = '';
  bool _archived = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    bool clear = false,
  }) async {
    if (_busy) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      final categories = await widget.repository.categories();
      if (mounted) {
        setState(() {
          _categories = categories;
          if (clear) {
            _name.clear();
            _nature = ExpenseNature.unclassified;
            _archived = false;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = expenseError(l10n, error));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _action(ExpenseCategory category, _CategoryAction action) async {
    final l10n = AppLocalizations.of(context)!;
    switch (action) {
      case _CategoryAction.archive:
        await _mutate(
          () => widget.repository.setCategoryArchived(
            category,
            !category.archived,
          ),
        );
      case _CategoryAction.delete:
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.expenseDeleteCategory),
            content: Text(
              '${category.name}\n\n${l10n.expenseDeleteCategoryHint}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.expenseDeleteCategory),
              ),
            ],
          ),
        );
        if (mounted && confirm == true) {
          await _mutate(() => widget.repository.deleteCategory(category));
        }
      case _CategoryAction.edit:
        final result = await showDialog<(String, ExpenseNature)>(
          context: context,
          builder: (_) => _CategoryEditor(category: category),
        );
        if (mounted && result != null) {
          await _mutate(
            () => widget.repository.updateCategory(
              category,
              result.$1,
              result.$2,
            ),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final visible = _categories.where(
      (c) =>
          c.archived == _archived &&
          c.name.toLowerCase().contains(_search.trim().toLowerCase()),
    );
    return CommerceEditorDialog(
      title: l10n.expenseCategories,
      busy: _busy,
      error: _error,
      maxWidth: 650,
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
      children: [
        Text(l10n.expenseCategoryHint),
        const SizedBox(height: 14),
        TextField(
          key: const Key('expense-category-name'),
          controller: _name,
          enabled: !_busy,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: l10n.expenseCategoryName,
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        _NatureField(
          value: _nature,
          onChanged: _busy ? null : (v) => setState(() => _nature = v),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.expenseNatureHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            key: const Key('expense-category-add'),
            onPressed: _busy
                ? null
                : () => _mutate(
                    () => widget.repository.createCategory(
                      _name.text,
                      nature: _nature,
                    ),
                    clear: true,
                  ),
            icon: const Icon(Icons.add),
            label: Text(l10n.expenseAddCategory),
          ),
        ),
        const Divider(),
        TextField(
          enabled: !_busy,
          onChanged: (v) => setState(() => _search = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l10n.expenseCategorySearch,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(l10n.expenseActiveCategories),
              selected: !_archived,
              onSelected: _busy
                  ? null
                  : (_) => setState(() => _archived = false),
            ),
            ChoiceChip(
              label: Text(l10n.expenseArchivedCategories),
              selected: _archived,
              onSelected: _busy
                  ? null
                  : (_) => setState(() => _archived = true),
            ),
          ],
        ),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(l10n.expenseNoCategories),
          ),
        for (final category in visible)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(category.name),
            subtitle: Text(
              '${expenseNatureLabel(l10n, category.nature)} · ${l10n.expenseMovementCount}: ${category.usageCount}',
            ),
            trailing: PopupMenuButton<_CategoryAction>(
              key: ValueKey(('expense-category-menu', category.id)),
              enabled: !_busy,
              onSelected: (action) => _action(category, action),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _CategoryAction.edit,
                  child: Text(l10n.expenseEditCategory),
                ),
                PopupMenuItem(
                  value: _CategoryAction.archive,
                  child: Text(
                    category.archived
                        ? l10n.expenseRestore
                        : l10n.expenseArchive,
                  ),
                ),
                if (category.usageCount == 0)
                  PopupMenuItem(
                    value: _CategoryAction.delete,
                    child: Text(l10n.expenseDeleteCategory),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

final class _NatureField extends StatelessWidget {
  const _NatureField({required this.value, required this.onChanged});
  final ExpenseNature value;
  final ValueChanged<ExpenseNature>? onChanged;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<ExpenseNature>(
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.expenseNature),
      items: [
        for (final nature in ExpenseNature.values)
          DropdownMenuItem(
            value: nature,
            child: Text(
              expenseNatureLabel(l10n, nature),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged == null
          ? null
          : (v) {
              if (v != null) {
                onChanged!(v);
              }
            },
    );
  }
}

final class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({required this.category});
  final ExpenseCategory category;
  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

final class _CategoryEditorState extends State<_CategoryEditor> {
  late final _name = TextEditingController(text: widget.category.name);
  late ExpenseNature _nature = widget.category.nature;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return CommerceEditorDialog(
      title: l10n.expenseEditCategory,
      busy: false,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((_name.text, _nature)),
          child: Text(l10n.expenseSaveCategory),
        ),
      ],
      children: [
        TextField(
          controller: _name,
          enabled: widget.category.usageCount == 0,
          maxLength: 80,
          decoration: InputDecoration(labelText: l10n.expenseCategoryName),
        ),
        const SizedBox(height: 12),
        _NatureField(
          value: _nature,
          onChanged: (v) => setState(() => _nature = v),
        ),
        const SizedBox(height: 8),
        Text(l10n.expenseNatureHint),
      ],
    );
  }
}
