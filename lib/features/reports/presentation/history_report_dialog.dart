import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/business_report.dart';
import 'report_sections.dart';

final class HistoryReportDialog extends StatefulWidget {
  const HistoryReportDialog({required this.load, super.key});
  final Future<List<SalesReport>> Function(ReportRequest request) load;
  @override
  State<HistoryReportDialog> createState() => _HistoryReportDialogState();
}

final class _HistoryReportDialogState extends State<HistoryReportDialog> {
  ReportRequest? _request;
  late Future<List<SalesReport>> _report = _load();
  Future<List<SalesReport>> _load() {
    _request?.cancel();
    final request = _request = ReportRequest();
    final future = widget.load(request);
    future.ignore();
    return future;
  }

  @override
  void dispose() {
    _request?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.reportHistoryTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: l.close,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(l.reportHistoryScope),
                const SizedBox(height: 12),
                FutureBuilder<List<SalesReport>>(
                  future: _report,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final reports = snapshot.data;
                    if (reports == null) {
                      return TextButton(
                        onPressed: () => setState(() => _report = _load()),
                        child: Text(l.retry),
                      );
                    }
                    if (reports.isEmpty) {
                      return Text(l.reportNoData);
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final r in reports)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ReportPanel(
                              title: r.gross.currency.code,
                              child: SalesReportDetails(report: r),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
