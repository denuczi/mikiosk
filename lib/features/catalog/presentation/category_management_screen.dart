import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/catalog_models.dart';
import 'catalog_archive_dialogs.dart';
import 'category_editor_dialog.dart';

/// Category administration is a separate view, not hundreds of horizontal
/// filter tabs. Products retain category IDs when names are edited.
final class CategoryManagementScreen extends ConsumerStatefulWidget {
  const CategoryManagementScreen({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  ConsumerState<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

final class _CategoryManagementScreenState
    extends ConsumerState<CategoryManagementScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  bool _showDeleted = false;
  bool _busy = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _edit([ProductCategory? category]) async {
    await showDialog<bool>(
      context: context,
      builder: (context) => CategoryEditorDialog(existing: category),
    );
    if (mounted) _searchFocus.requestFocus();
  }

  Future<void> _archive(ProductCategory category) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final commands = await ref.read(catalogCommandsProvider.future);
      final count = await commands.countProductsInCategory(category);
      if (!mounted) return;
      final confirmed = await confirmCategoryArchive(
        context,
        category.name,
        count,
      );
      if (!mounted || !confirmed) return;
      await commands.archiveCategory(
        category,
        unassignProducts: count > 0,
        expectedLinkedProducts: count,
      );
      if (mounted) _notify(l10n.categoryDeleted);
    } on CatalogException catch (error) {
      if (mounted) {
        _notify(switch (error.code) {
          CatalogErrorCode.staleRecord => l10n.archiveStaleRecord,
          CatalogErrorCode.categoryHasProducts => l10n.categoryHasProducts,
          _ => l10n.archiveActionFailed,
        });
      }
    } catch (_) {
      if (mounted) {
        _notify(l10n.archiveActionFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore(ProductCategory category) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final commands = await ref.read(catalogCommandsProvider.future);
      await commands.restoreCategory(category);
      if (mounted) _notify(l10n.categoryRestored);
    } on CatalogException catch (error) {
      if (mounted) {
        _notify(switch (error.code) {
          CatalogErrorCode.staleRecord => l10n.archiveStaleRecord,
          CatalogErrorCode.invalidCategory => l10n.categoryNameAlreadyUsed,
          _ => l10n.archiveActionFailed,
        });
      }
    } catch (_) {
      if (mounted) {
        _notify(l10n.archiveActionFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categoriesState = _showDeleted
        ? ref.watch(archivedCatalogCategoriesProvider)
        : ref.watch(catalogCategoriesProvider);
    // Counts are computed by SQLite, not by materializing the entire catalog.
    final countsState = _showDeleted
        ? null
        : ref.watch(catalogCategoryCountsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('categories-back'),
                tooltip: l10n.backToProducts,
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.categoryManagement,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.categoryManagementHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final search = TextField(
                key: const Key('category-management-search'),
                controller: _searchController,
                focusNode: _searchFocus,
                autofocus: true,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: l10n.searchCategories,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.clearFilters,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                            _searchFocus.requestFocus();
                          },
                        ),
                ),
              );
              final createButton = FilledButton.icon(
                key: const Key('category-add'),
                onPressed: _edit,
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.addCategory),
              );
              if (constraints.maxWidth < 510) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    search,
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: createButton,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 12),
                  createButton,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('category-active-filter'),
                  label: Text(l10n.activeCategories),
                  selected: !_showDeleted,
                  onSelected: (_) => setState(() => _showDeleted = false),
                ),
                ChoiceChip(
                  key: const Key('category-deleted-filter'),
                  label: Text(l10n.deletedCategories),
                  selected: _showDeleted,
                  onSelected: (_) => setState(() => _showDeleted = true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: categoriesState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: TextButton(
                  onPressed: () {
                    if (_showDeleted) {
                      ref.invalidate(archivedCatalogCategoriesProvider);
                    } else {
                      ref.invalidate(catalogCategoriesProvider);
                    }
                  },
                  child: Text(l10n.retry),
                ),
              ),
              data: (categories) {
                final matches = categories
                    .where(
                      (category) =>
                          category.name.toLowerCase().contains(_query),
                    )
                    .toList(growable: false);
                if (categories.isEmpty) {
                  return Center(
                    child: Text(
                      _showDeleted
                          ? l10n.noDeletedCategories
                          : l10n.noCategoriesYet,
                    ),
                  );
                }
                if (matches.isEmpty) {
                  return Center(child: Text(l10n.noCategoriesFound));
                }
                final counts = countsState?.value ?? const <String, int>{};
                return ListView.separated(
                  key: const Key('category-management-list'),
                  itemCount: matches.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final category = matches[index];
                    return Material(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(13),
                      child: ListTile(
                        key: Key('category-management-${category.id}'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                          side: BorderSide(
                            color: Theme.of(context).dividerColor,
                          ),
                        ),
                        title: Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          _showDeleted
                              ? l10n.deletedCategoryStatus
                              : countsState?.isLoading == true
                              ? l10n.loading
                              : countsState?.hasError == true
                              ? l10n.catalogLoadFailed
                              : l10n.categoryProductCount(
                                  counts[category.id] ?? 0,
                                ),
                        ),
                        trailing: _showDeleted
                            ? IconButton(
                                key: Key('category-restore-${category.id}'),
                                tooltip: l10n.restoreCategory,
                                icon: const Icon(Icons.restore_rounded),
                                onPressed: _busy
                                    ? null
                                    : () => _restore(category),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: Key('category-edit-${category.id}'),
                                    tooltip: l10n.editCategory,
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: _busy
                                        ? null
                                        : () => _edit(category),
                                  ),
                                  IconButton(
                                    key: Key('category-delete-${category.id}'),
                                    tooltip: l10n.deleteCategory,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                    ),
                                    onPressed: _busy
                                        ? null
                                        : () => _archive(category),
                                  ),
                                ],
                              ),
                        onTap: _busy
                            ? null
                            : _showDeleted
                            ? () => _restore(category)
                            : () => _edit(category),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
