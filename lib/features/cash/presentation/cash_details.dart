part of 'cash_screen.dart';

final class _CashDetails extends StatefulWidget {
  const _CashDetails({
    required this.repository,
    required this.allowExport,
    required this.session,
    this.onOpenSale,
  });
  final CashRepository repository;
  final bool allowExport;
  final CashSession session;
  final Future<void> Function(BuildContext, String)? onOpenSale;
  @override
  State<_CashDetails> createState() => _CashDetailsState();
}

final class _CashDetailsState extends State<_CashDetails> {
  int? _beforeId;
  final _previous = <int?>[];
  late Future<List<CashMovement>> _data = widget.repository.movements(
    widget.session,
  );
  late final Future<Map<PaymentKind, Money>> _payments = widget.repository
      .paymentBreakdown(widget.session);
  int _tab = 0;
  String? _saleBefore;
  final _salePrevious = <String?>[];
  late Future<List<CashSale>> _sales = widget.repository.sales(widget.session);
  void _refreshSales() => setState(() {
    _sales = widget.repository.sales(widget.session, beforeId: _saleBefore);
  });
  void _refresh() => setState(() {
    _data = widget.repository.movements(widget.session, beforeId: _beforeId);
  });
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return CommerceEditorDialog(
      title: '${l10n.cashDetails} #${widget.session.id}',
      busy: false,
      maxWidth: 720,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
      children: [
        if (widget.allowExport)
          Align(
            alignment: Alignment.centerRight,
            child: PdfExportButton(
              load: (sources, _, _) =>
                  sources.cash(widget.repository, widget.session),
            ),
          ),
        CashSessionSummary(session: widget.session),
        const Divider(height: 28),
        CashNonCashSummary(session: widget.session),
        const Divider(height: 28),
        Text(
          l10n.cashPaymentBreakdown,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        FutureBuilder<Map<PaymentKind, Money>>(
          future: _payments,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return Text(l10n.cashLoadFailed);
            final amounts = snapshot.requireData;
            return Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final kind in PaymentKind.values)
                  if (amounts.containsKey(kind))
                    Text(
                      '${paymentKindLabel(l10n, kind)}: ${MoneyDisplay.of(context).formatWithCode(amounts[kind]!)}',
                    ),
              ],
            );
          },
        ),
        const Divider(height: 28),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(l10n.cashMovements),
              selected: _tab == 0,
              onSelected: (_) => setState(() => _tab = 0),
            ),
            ChoiceChip(
              label: Text(
                '${l10n.cashSessionSales} (${widget.session.saleCount})',
              ),
              selected: _tab == 1,
              onSelected: (_) => setState(() => _tab = 1),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_tab == 0)
          FutureBuilder<List<CashMovement>>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return OutlinedButton(
                  onPressed: _refresh,
                  child: Text(l10n.cashLoadFailed),
                );
              }
              final rows = snapshot.requireData;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rows.isEmpty) Text(l10n.cashHistoryEmpty),
                  for (final row in rows.take(CashRepository.pageSize))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${row.kind == CashMovementKind.deposit ? l10n.cashDeposit : l10n.cashWithdrawal} · ${MoneyDisplay.of(context).formatWithCode(row.amount)}',
                      ),
                      subtitle: Text(
                        '${row.reason}\n${row.expenseSequence == null ? '' : '${l10n.expenseCashOrigin} #${row.expenseSequence} · '}${formatCashDate(context, row.recordedAt)}${row.saleReturnId == null ? '' : '\n${l10n.returnCashOrigin}: ${row.saleReturnId}'}',
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      if (_previous.isNotEmpty)
                        OutlinedButton(
                          onPressed: () {
                            _beforeId = _previous.removeLast();
                            _refresh();
                          },
                          child: Text(l10n.cashPrevious),
                        ),
                      if (rows.length > CashRepository.pageSize)
                        OutlinedButton(
                          onPressed: () {
                            _previous.add(_beforeId);
                            _beforeId = rows[CashRepository.pageSize - 1].id;
                            _refresh();
                          },
                          child: Text(l10n.cashNext),
                        ),
                    ],
                  ),
                ],
              );
            },
          )
        else
          FutureBuilder<List<CashSale>>(
            future: _sales,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return OutlinedButton(
                  onPressed: _refreshSales,
                  child: Text(l10n.cashLoadFailed),
                );
              }
              final rows = snapshot.requireData;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rows.isEmpty) Text(l10n.cashHistoryEmpty),
                  for (final row in rows.take(CashRepository.pageSize))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        MoneyDisplay.of(context).formatWithCode(row.total),
                      ),
                      subtitle: Text(
                        '${formatCashDate(context, row.finalizedAt)} · ${row.id}',
                      ),
                      trailing: widget.onOpenSale == null
                          ? null
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: widget.onOpenSale == null
                          ? null
                          : () => widget.onOpenSale!(context, row.id),
                    ),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      if (_salePrevious.isNotEmpty)
                        OutlinedButton(
                          onPressed: () {
                            _saleBefore = _salePrevious.removeLast();
                            _refreshSales();
                          },
                          child: Text(l10n.cashPrevious),
                        ),
                      if (rows.length > CashRepository.pageSize)
                        OutlinedButton(
                          onPressed: () {
                            _salePrevious.add(_saleBefore);
                            _saleBefore = rows[CashRepository.pageSize - 1].id;
                            _refreshSales();
                          },
                          child: Text(l10n.cashNext),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
