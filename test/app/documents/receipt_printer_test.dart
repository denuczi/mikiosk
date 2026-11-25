import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/documents/receipt_pdf.dart';
import 'package:mikiosk/app/documents/receipt_printer.dart';
import 'package:mikiosk/core/domain/receipt_preferences.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

void main() {
  final pdf = ReceiptPdf(Uint8List(0), PdfPageFormat.a4, 1, false);
  const settings = ReceiptPreferences();

  test(
    'concurrent submissions are rejected; failed jobs are never retried',
    () async {
      final response = Completer<bool>();
      var attempts = 0;
      final printer = ReceiptPrinter(
        submit: (_, _, _) {
          attempts++;
          return response.future;
        },
      );
      final first = printer.send(pdf, settings, direct: true);
      await expectLater(
        printer.send(pdf, settings, direct: true),
        throwsStateError,
      );
      final failure = expectLater(first, throwsStateError);
      response.completeError(StateError('Unknown spool result'));
      await failure;
      expect(attempts, 1);
    },
  );

  test(
    'a failure releases the submission guard for a deliberate retry',
    () async {
      var attempts = 0;
      final printer = ReceiptPrinter(submit: (_, _, _) async => ++attempts > 1);
      expect(await printer.send(pdf, settings, direct: true), isFalse);
      expect(await printer.send(pdf, settings, direct: false), isTrue);
      expect(attempts, 2);
    },
  );

  test('missing or ambiguous printers do not redirect to another device', () {
    const available = Printer(
      url: 'a',
      name: 'A',
      isDefault: true,
      isAvailable: true,
    );
    const unavailable = Printer(url: 'b', name: 'B', isAvailable: false);
    expect(selectReceiptPrinter([available, unavailable], ''), available);
    expect(
      () => selectReceiptPrinter([available, unavailable], 'b'),
      throwsStateError,
    );
    expect(
      () => selectReceiptPrinter([available, available], 'a'),
      throwsStateError,
    );
  });
}
