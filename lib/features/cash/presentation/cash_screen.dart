import '../../access/domain/commercial_access.dart';
import '../../../app/documents/pdf_export_button.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/commerce_editor_dialog.dart';
import '../../../app/widgets/management_page_header.dart';
import '../../../app/widgets/payment_kind_label.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/money_display.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sales/domain/sale_payments.dart';
import '../domain/cash_session.dart';
import 'cash_session_widgets.dart';

part 'cash_editor.dart';
part 'cash_details.dart';

final class CashScreen extends StatefulWidget {
  const CashScreen({
    required this.repository,
    required this.currency,
    this.onOpenSale,
    this.onOpenPos,
    this.onOpenHistory,
    this.allowManualMovements = true,
    this.approvalPrompt,
    this.allowExport = true,
    super.key,
  });
  final CashRepository repository;
  final bool allowManualMovements, allowExport;
  final OwnerApprovalPrompt? approvalPrompt;
  final Currency currency;
  final VoidCallback? onOpenPos, onOpenHistory;
  final Future<void> Function(BuildContext, String)? onOpenSale;

  @override
  State<CashScreen> createState() => _CashScreenState();
}

final class _CashScreenState extends State<CashScreen> {
  late Future<(CashSession?, List<CashSession>, bool)> _data = _load();
  int? _beforeId;
  final _previous = <int?>[];
  bool _dialogOpen = false;

  Future<(CashSession?, List<CashSession>, bool)> _load() async => (
    await widget.repository.current(),
    await widget.repository.history(beforeId: _beforeId),
    await widget.repository.hasPendingCheckout(),
  );

  @override
  void didUpdateWidget(covariant CashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.currency != widget.currency) {
      _beforeId = null;
      _previous.clear();
      _data = _load();
    }
  }

  void _refresh() => setState(() {
    _data = _load();
  });

  Future<void> _edit(_CashAction action, [CashSession? session]) async {
    if (_dialogOpen ||
        (!widget.allowManualMovements &&
            (action == _CashAction.deposit ||
                action == _CashAction.withdrawal))) {
      return;
    }
    _dialogOpen = true;
    try {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _CashEditor(
          repository: widget.repository,
          currency: widget.currency,
          action: action,
          session: session,
          approvalPrompt: widget.approvalPrompt,
        ),
      );
    } finally {
      _dialogOpen = false;
      if (mounted) {
        _refresh();
      }
    }
  }

  Future<void> _detail(CashSession session) async {
    if (_dialogOpen) {
      return;
    }
    _dialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => _CashDetails(
          allowExport: widget.allowExport,
          repository: widget.repository,
          session: session,
          onOpenSale: widget.onOpenSale,
        ),
      );
    } finally {
      _dialogOpen = false;
      if (mounted) {
        _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ManagementPageHeader(
            title: l10n.cashTitle,
            description: l10n.cashSubtitle,
            compactAction: true,
            action: IconButton(
              tooltip: l10n.retry,
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<(CashSession?, List<CashSession>, bool)>(
              future: _data,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: OutlinedButton(
                      onPressed: _refresh,
                      child: Text(l10n.cashLoadFailed),
                    ),
                  );
                }
                final (current, history, pending) = snapshot.requireData;
                final visibleHistory = history
                    .take(CashRepository.pageSize)
                    .toList(growable: false);
                return ListView(
                  children: [
                    CashPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                current == null
                                    ? Icons.lock_outline
                                    : Icons.lock_open_rounded,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      current == null
                                          ? l10n.cashClosed
                                          : '${l10n.cashOpen} · #${current.id}',
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (current != null)
                                      Text(
                                        '${l10n.cashOpenedAt}: ${formatCashDate(context, current.openedAt)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (pending) ...[
                            const SizedBox(height: 14),
                            _PendingNotice(
                              onOpenPos: widget.onOpenPos,
                              onOpenHistory: widget.onOpenHistory,
                            ),
                          ],
                          const SizedBox(height: 18),
                          if (current == null) ...[
                            Text(
                              l10n.cashClosedIntro,
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton.icon(
                                key: const Key('cash-open'),
                                onPressed: pending
                                    ? null
                                    : () => _edit(_CashAction.open),
                                icon: const Icon(Icons.add_rounded),
                                label: Text(l10n.cashOpenAction),
                              ),
                            ),
                          ] else ...[
                            CashSessionSummary(session: current),
                            const Divider(height: 30),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final secondary = Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (widget.allowManualMovements)
                                      OutlinedButton.icon(
                                        key: const Key('cash-deposit'),
                                        onPressed: pending
                                            ? null
                                            : () => _edit(
                                                _CashAction.deposit,
                                                current,
                                              ),
                                        icon: const Icon(Icons.add_rounded),
                                        label: Text(l10n.cashDeposit),
                                      ),
                                    if (widget.allowManualMovements)
                                      OutlinedButton.icon(
                                        key: const Key('cash-withdraw'),
                                        onPressed: pending
                                            ? null
                                            : () => _edit(
                                                _CashAction.withdrawal,
                                                current,
                                              ),
                                        icon: const Icon(Icons.remove_rounded),
                                        label: Text(l10n.cashWithdrawal),
                                      ),
                                    TextButton(
                                      onPressed: () => _detail(current),
                                      child: Text(l10n.cashDetails),
                                    ),
                                  ],
                                );
                                final close = FilledButton(
                                  key: const Key('cash-close'),
                                  onPressed: pending
                                      ? null
                                      : () => _edit(_CashAction.close, current),
                                  child: Text(l10n.cashCloseAction),
                                );
                                if (constraints.maxWidth <
                                    850 *
                                        (MediaQuery.textScalerOf(context)
                                                .scale(14) /
                                            14)) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      secondary,
                                      const SizedBox(height: 12),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: close,
                                      ),
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(child: secondary),
                                    const SizedBox(width: 12),
                                    close,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(l10n.cashHelpTitle),
                                    scrollable: true,
                                    content: Text(l10n.cashAccountHint),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
                                        child: Text(l10n.close),
                                      ),
                                    ],
                                  ),
                                ),
                                icon: const Icon(Icons.info_outline, size: 18),
                                label: Text(l10n.cashHelpTitle),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (current != null) ...[
                      const SizedBox(height: 12),
                      CashPanel(child: CashNonCashSummary(session: current)),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      l10n.cashHistory,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (history.isEmpty)
                      CashPanel(
                        child: Text(
                          _beforeId == null
                              ? l10n.cashNoClosures
                              : l10n.cashHistoryEmpty,
                        ),
                      )
                    else
                      CashPanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < visibleHistory.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              CashClosureRow(
                                key: ValueKey(
                                  'cash-history-${visibleHistory[i].id}',
                                ),
                                session: visibleHistory[i],
                                onTap: () => _detail(visibleHistory[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      children: [
                        if (_previous.isNotEmpty)
                          OutlinedButton(
                            onPressed: () {
                              _beforeId = _previous.removeLast();
                              _refresh();
                            },
                            child: Text(l10n.cashPrevious),
                          ),
                        if (history.length > CashRepository.pageSize)
                          OutlinedButton(
                            onPressed: () {
                              _previous.add(_beforeId);
                              _beforeId =
                                  history[CashRepository.pageSize - 1].id;
                              _refresh();
                            },
                            child: Text(l10n.cashNext),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _PendingNotice extends StatelessWidget {
  const _PendingNotice({this.onOpenPos, this.onOpenHistory});
  final VoidCallback? onOpenPos, onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.cashPendingTitle,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(l10n.cashPendingHelp),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (onOpenPos != null)
              TextButton(
                onPressed: onOpenPos,
                child: Text(l10n.cashAccessGoToPos),
              ),
            if (onOpenHistory != null)
              TextButton(
                onPressed: onOpenHistory,
                child: Text(l10n.salesHistoryTitle),
              ),
          ],
        ),
      ],
    );
  }
}
