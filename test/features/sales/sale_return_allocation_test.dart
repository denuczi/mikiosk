import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/sales/domain/sale_return.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';

void main() {
  test('refund cap preserves reachable noncash payments and tender order', () {
    const payments = <ReturnTender>[
      (position: 0, kind: PaymentKind.bankTransfer, minor: 100),
      (position: 1, kind: PaymentKind.cash, minor: 200),
      (position: 2, kind: PaymentKind.debitCard, minor: 300),
    ];
    expect(ReturnAllocation.maximumRefundable(payments, 0), 100);
    expect(ReturnAllocation.maximumRefundable(payments, 150), 250);
    expect(ReturnAllocation.maximumRefundable(payments, 200), 600);
    expect(ReturnAllocation.maximumRefundable(payments, -1), 100);
    expect(ReturnAllocation.maximumRefundable(payments.sublist(1), 0), 0);
    expect(ReturnAllocation.maximumRefundable([payments.first], 0), 100);
  });
  test(
    'cumulative partial allocations reconcile exact historical minor units',
    () {
      for (final amount in [0, 1, 2, 10, 999, 9223372036854775807]) {
        for (final quantity in [1, 3, 7, 375]) {
          var total = BigInt.zero;
          for (var q = 0; q < quantity; q++) {
            final portion = ReturnAllocation.slice(amount, quantity, q, 1);
            expect(portion, greaterThanOrEqualTo(0));
            total += BigInt.from(portion);
          }
          expect(total, BigInt.from(amount));
        }
      }
    },
  );
  test('invalid return quantities cannot be allocated', () {
    expect(
      () => ReturnAllocation.slice(10, 3, 2, 2),
      throwsA(isA<SaleReturnException>()),
    );
    expect(
      () => ReturnAllocation.slice(-1, 3, 0, 1),
      throwsA(isA<SaleReturnException>()),
    );
  });
}
