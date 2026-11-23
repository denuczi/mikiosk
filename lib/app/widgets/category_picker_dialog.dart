import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../features/catalog/domain/catalog_models.dart';
import '../../l10n/generated/app_localizations.dart';

/// Represents an explicit category choice. A null ID means the unfiltered or
/// uncategorized option; a null dialog result means the user cancelled.
final class CategorySelection {
  const CategorySelection(this.categoryId);

  final String? categoryId;
}

/// Searches a potentially large catalog without building one widget per item.
/// This shared picker is used by the POS filter and the product editor.
final class CategoryPickerDialog extends StatefulWidget {
  const CategoryPickerDialog({
    required this.categories,
    required this.selectedCategoryId,
    required this.forProduct,
    super.key,
  });

  final List<ProductCategory> categories;
  final String? selectedCategoryId;
  final bool forProduct;

  @override
  State<CategoryPickerDialog> createState() => _CategoryPickerDialogState();
}

final class _CategoryPickerDialogState extends State<CategoryPickerDialog> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _choose(String? id) {
    Navigator.of(context).pop(CategorySelection(id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final allLabel = widget.forProduct ? l10n.noCategory : l10n.allCategories;
    final matches = widget.categories
        .where((category) => category.name.toLowerCase().contains(_query))
        .toList(growable: false);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            height: math.min(520, MediaQuery.sizeOf(context).height * 0.68),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.chooseCategory,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('category-picker-search'),
                  controller: _search,
                  autofocus: true,
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  onSubmitted: (_) {
                    if (matches.length == 1) {
                      _choose(matches.single.id);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: l10n.searchCategories,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    key: const Key('category-picker-list'),
                    itemCount: matches.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return ListTile(
                          key: const Key('category-option-all'),
                          title: Text(allLabel),
                          selected: widget.selectedCategoryId == null,
                          trailing: widget.selectedCategoryId == null
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => _choose(null),
                        );
                      }
                      final category = matches[index - 1];
                      final selected = widget.selectedCategoryId == category.id;
                      return ListTile(
                        key: Key('category-option-${category.id}'),
                        title: Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: selected,
                        trailing: selected
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () => _choose(category.id),
                      );
                    },
                  ),
                ),
                if (matches.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      l10n.noCategoriesFound,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
