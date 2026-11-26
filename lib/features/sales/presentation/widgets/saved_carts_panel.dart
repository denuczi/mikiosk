import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets/catalog_pager.dart';
import '../../../../core/presentation/money_display.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/draft_cart.dart';
import '../../domain/saved_draft.dart';

/// Saved purchases stay in the workspace; inspection and deletion are explicit.
final class SavedCartsPanel extends StatefulWidget {
  const SavedCartsPanel({
    required this.drafts,
    required this.canResume,
    required this.busy,
    required this.maxListHeight,
    required this.onResume,
    required this.onDiscard,
    required this.onClose,
    this.totalCount,
    this.offset = 0,
    this.pageSize = 30,
    this.onPageChanged,
    super.key,
  });

  final List<SavedDraft> drafts;
  final bool canResume;
  final bool busy;
  final double maxListHeight;
  final Future<bool> Function(SavedDraft) onResume;
  final Future<bool> Function(SavedDraft) onDiscard;
  final VoidCallback onClose;
  final int? totalCount;
  final int offset, pageSize;
  final ValueChanged<int>? onPageChanged;

  @override
  State<SavedCartsPanel> createState() => _SavedCartsPanelState();
}

final class _SavedCartsPanelState extends State<SavedCartsPanel> {
  bool _working = false;
  bool _dialogOpen = false;
  final _listController = ScrollController();

  @override
  void didUpdateWidget(covariant SavedCartsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.offset != oldWidget.offset) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _listController.hasClients) _listController.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _listController.dispose();
    super.dispose();
  }

  Future<void> _execute(Future<bool> Function() action) async {
    if (_working || widget.busy) return;
    setState(() => _working = true);
    try {
      await action();
    } on Object {
      // The owning screen reports persistence errors and keeps the list open.
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _confirmDiscard(SavedDraft draft) async {
    if (_dialogOpen || _working || widget.busy) return;
    setState(() => _dialogOpen = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('delete-saved-cart-dialog'),
          scrollable: true,
          insetPadding: const EdgeInsets.all(20),
          titleTextStyle: Theme.of(dialogContext).textTheme.titleMedium,
          title: Text(l10n.savedCartDeleteTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tooltip(
                message: draft.title,
                child: Text(
                  draft.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(dialogContext).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.discardParkedDraftConfirm,
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('cancel-delete-saved-cart'),
              autofocus: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: Key('confirm-delete-saved-cart-${draft.id}'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.savedCartDeleteAction),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted && !widget.busy) {
        await _execute(() => widget.onDiscard(draft));
      }
    } finally {
      if (mounted) setState(() => _dialogOpen = false);
    }
  }

  Future<void> _inspect(SavedDraft draft) async {
    if (_dialogOpen || _working || widget.busy) return;
    setState(() => _dialogOpen = true);
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _SavedCartDetails(draft: draft),
      );
    } finally {
      if (mounted) setState(() => _dialogOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final busy = widget.busy || _working || _dialogOpen;
    final money = MoneyDisplay.of(context);
    final total = widget.totalCount ?? widget.drafts.length;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact =
                          constraints.maxWidth /
                              MediaQuery.textScalerOf(context).scale(1) <
                          300;
                      return Semantics(
                        label: l10n.parkedDraftsCount(total),
                        excludeSemantics: true,
                        child: Text(
                          compact
                              ? l10n.parkedDrafts
                              : l10n.parkedDraftsCount(total),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              (compact
                                      ? theme.textTheme.titleSmall
                                      : theme.textTheme.titleMedium)
                                  ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('close-saved-carts'),
                  tooltip: l10n.close,
                  onPressed: busy ? null : widget.onClose,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: widget.maxListHeight),
              child: widget.drafts.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shopping_bag_outlined,
                            size: 32,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.noParkedDrafts,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : Scrollbar(
                      controller: _listController,
                      thumbVisibility: true,
                      child: ListView.separated(
                        controller: _listController,
                        key: const Key('saved-carts-list'),
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            widget.drafts.length + (widget.canResume ? 0 : 1),
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (!widget.canResume && index == 0) {
                            return Text(
                              l10n.cannotResumeDraft,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            );
                          }
                          final draft =
                              widget.drafts[index - (widget.canResume ? 0 : 1)];
                          return DecoratedBox(
                            key: ValueKey(draft.id),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              border: Border.all(color: colors.outlineVariant),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Tooltip(
                                          message: draft.title,
                                          child: Text(
                                            draft.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        key: Key(
                                          'delete-saved-cart-${draft.id}',
                                        ),
                                        tooltip: l10n.discardParkedDraft,
                                        onPressed: busy
                                            ? null
                                            : () => _confirmDiscard(draft),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    l10n.savedCartProductCount(
                                      draft.cart.lineCount,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        l10n.subtotal,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      Text(
                                        money.format(draft.cart.subtotal),
                                        style: theme.textTheme.titleMedium,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        key: Key(
                                          'inspect-saved-cart-${draft.id}',
                                        ),
                                        onPressed: busy
                                            ? null
                                            : () => _inspect(draft),
                                        icon: const Icon(
                                          Icons.receipt_long_outlined,
                                          size: 18,
                                        ),
                                        label: Text(l10n.savedCartViewContents),
                                      ),
                                      FilledButton.tonal(
                                        key: Key(
                                          'resume-saved-cart-${draft.id}',
                                        ),
                                        onPressed: busy || !widget.canResume
                                            ? null
                                            : () => _execute(
                                                () => widget.onResume(draft),
                                              ),
                                        child: Text(l10n.resumeDraft),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
          if (widget.onPageChanged != null && total > widget.pageSize)
            CatalogPager(
              offset: widget.offset,
              limit: widget.pageSize,
              total: total,
              enabled: !busy,
              onPrevious: () =>
                  widget.onPageChanged!(widget.offset - widget.pageSize),
              onNext: () =>
                  widget.onPageChanged!(widget.offset + widget.pageSize),
            ),
        ],
      ),
    );
  }
}

final class _SavedCartDetails extends StatefulWidget {
  const _SavedCartDetails({required this.draft});

  final SavedDraft draft;

  @override
  State<_SavedCartDetails> createState() => _SavedCartDetailsState();
}

final class _SavedCartDetailsState extends State<_SavedCartDetails> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final money = MoneyDisplay.of(context);
    final lines = draft.cart.lines.values.toList(growable: false);
    return AlertDialog(
      key: const Key('saved-cart-details-dialog'),
      insetPadding: const EdgeInsets.all(20),
      titleTextStyle: theme.textTheme.titleMedium,
      title: Text(l10n.savedCartViewContents),
      content: SizedBox(
        width: 520,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
          ),
          child: Scrollbar(
            controller: _controller,
            thumbVisibility: true,
            child: ListView.separated(
              controller: _controller,
              key: Key('saved-cart-lines-${draft.id}'),
              shrinkWrap: true,
              itemCount: lines.length + 1,
              separatorBuilder: (_, _) => const Divider(height: 24),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Tooltip(
                    message: draft.title,
                    child: Text(
                      draft.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return _SavedCartLine(
                  line: lines[index - 1],
                  money: money,
                  l10n: l10n,
                  theme: theme,
                );
              },
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('close-saved-cart-details'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

final class _SavedCartLine extends StatelessWidget {
  const _SavedCartLine({
    required this.line,
    required this.money,
    required this.l10n,
    required this.theme,
  });

  final DraftCartLine line;
  final MoneyDisplay money;
  final AppLocalizations l10n;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final quantity = line.exactQuantity.toDecimalString().replaceFirst(
      '.',
      money.decimalSeparator,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tooltip(
          message: line.name,
          child: Text(
            line.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.savedCartQuantity('$quantity ${line.unit.symbol}'),
          key: Key('saved-cart-quantity-${line.productId}'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          '${l10n.cartUnitPrice}: ${money.format(line.unitPrice)} / ${line.unit.symbol}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
