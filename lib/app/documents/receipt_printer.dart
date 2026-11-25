import 'package:printing/printing.dart';

import '../../core/domain/receipt_preferences.dart';
import 'receipt_pdf.dart';

typedef ReceiptSubmission = Future<bool> Function(
  ReceiptPdf,
  ReceiptPreferences,
  bool,
);

/// Serialize physical submissions. Never retry or redirect an ambiguous job.
final class ReceiptPrinter {
  ReceiptPrinter({ReceiptSubmission? submit})
    : _submit = submit ?? _submitNative;
  final ReceiptSubmission _submit;
  bool _busy = false;

  Future<bool> send(
    ReceiptPdf pdf,
    ReceiptPreferences settings, {
    required bool direct,
  }) async {
    if (_busy) throw StateError('Receipt printer busy');
    _busy = true;
    try {
      settings.validate();
      return await _submit(pdf, settings, direct);
    } finally {
      _busy = false;
    }
  }
}

Printer selectReceiptPrinter(Iterable<Printer> printers, String url) {
  final matches = printers.where(
    (p) => p.isAvailable && (url.isEmpty ? p.isDefault : p.url == url),
  );
  if (matches.length != 1) {
    throw StateError('Selected printer unavailable or ambiguous');
  }
  return matches.single;
}

Future<bool> _submitNative(
  ReceiptPdf pdf,
  ReceiptPreferences settings,
  bool direct,
) async {
  final info = await Printing.info();
  if (!info.canPrint) throw StateError('Printing unavailable');
  if (!direct) {
    return Printing.layoutPdf(
      name: 'Mikiosk-receipt.pdf',
      format: pdf.format,
      dynamicLayout: false,
      onLayout: (_) async => pdf.bytes,
    );
  }
  if (!info.directPrint || !info.canListPrinters) {
    throw StateError('Direct printing unavailable');
  }
  final printer = selectReceiptPrinter(
    await Printing.listPrinters(),
    settings.printerUrl,
  );
  return await Printing.directPrintPdf(
    printer: printer,
    name: 'Mikiosk-receipt.pdf',
    format: pdf.format,
    dynamicLayout: false,
    forceCustomPrintPaper: settings.roll,
    onLayout: (_) async => pdf.bytes,
  );
}
