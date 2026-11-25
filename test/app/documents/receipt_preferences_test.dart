import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/app_preferences.dart';
import 'package:mikiosk/core/domain/receipt_preferences.dart';
import 'package:mikiosk/features/sales/domain/sale_history_filter.dart';
import 'package:mikiosk/features/sales/domain/sale_receipt_code.dart';

void main() {
  test('legacy preferences load safe defaults without a schema change', () {
    final old = const AppPreferences().toJson()..remove('receipts');
    expect(AppPreferences.fromJson(old).receipts, const ReceiptPreferences());
    final changed = const AppPreferences().copyWith(
      receipts: const ReceiptPreferences(
        paper: ReceiptPaper.thermal58,
        margin: 5,
        printerUrl: 'test-device',
        mode: ReceiptPrintMode.automatic,
        showSaleCode: true,
      ),
    );
    expect(AppPreferences.fromJson(changed.toJson()), changed);
    expect(changed.receipts.paperWidth, 58);
  });

  test('rejects invalid geometry and malformed preferences', () {
    expect(
      const ReceiptPreferences(
        paper: ReceiptPaper.thermal58,
        margin: 15,
      ).validate,
      throwsFormatException,
    );
    expect(
      const ReceiptPreferences(paper: ReceiptPaper.custom, width: 500).validate,
      throwsFormatException,
    );
    expect(
      () => ReceiptPreferences.fromJson({
        ...const ReceiptPreferences().toJson(),
        'showLogo': 'yes',
      }),
      throwsFormatException,
    );
    expect(
      () => ReceiptPreferences.fromJson({
        ...const ReceiptPreferences().toJson(),
        'mode': 'unknown',
      }),
      throwsFormatException,
    );
  });

  test('receipt identifiers resolve only full namespaced sale UUIDs', () {
    const id = '12345678-1234-7234-8234-123456789abc';
    final code = SaleReceiptCode.encode(id)!;
    final filter = SaleHistoryFilter(idPrefix: code);
    expect(filter.hasValidPrefix, isTrue);
    expect(filter.normalizedPrefix, id);
    expect(SaleReceiptCode.decode('MIKIOSK:SALE:123'), isNull);
    expect(
      const SaleHistoryFilter(idPrefix: 'MIKIOSK:SALE:123').hasValidPrefix,
      isFalse,
    );
    expect(const SaleHistoryFilter(idPrefix: '1234').hasValidPrefix, isTrue);
  });
}
