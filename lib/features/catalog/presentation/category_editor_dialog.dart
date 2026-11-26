import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/catalog_models.dart';

final class CategoryEditorDialog extends ConsumerStatefulWidget {
  const CategoryEditorDialog({this.existing, super.key});

  final ProductCategory? existing;

  @override
  ConsumerState<CategoryEditorDialog> createState() =>
      _CategoryEditorDialogState();
}

final class _CategoryEditorDialogState
    extends ConsumerState<CategoryEditorDialog> {
  late final TextEditingController _controller;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    final name = _controller.text;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final commands = await ref.read(catalogCommandsProvider.future);
      if (!mounted) return;
      if (widget.existing case final category?) {
        await commands.renameCategory(category, name);
      } else {
        await commands.addCategory(name);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on CatalogException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.code == CatalogErrorCode.staleRecord
              ? l10n.categoryChangedElsewhere
              : l10n.invalidProductCategory,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = l10n.catalogSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        widget.existing == null ? l10n.addCategory : l10n.editCategory,
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 120,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_saving) _save();
              },
              decoration: InputDecoration(
                labelText: l10n.categoryName,
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.saveCategory),
        ),
      ],
    );
  }
}
