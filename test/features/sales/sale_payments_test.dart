import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/sales/domain/sale_payments.dart';

void main() {
  for (final currency in [
    Currency('JPY', 0),
    Currency('EUR', 2),
    Currency('KWD', 3),
  ]) {
    test('exact split settlement and cash change in ${currency.code}', () {
      Money money(int minor) => Money(minor, currency);
      final payments = PaymentEngine.settle(money(1000), [
        PaymentInput(
          kind: PaymentKind.cash,
          applied: money(300),
          received: money(500),
        ),
        PaymentInput(kind: PaymentKind.debitCard, applied: money(500)),
        PaymentInput(
          kind: PaymentKind.bankTransfer,
          applied: money(200),
          reference: ' receipt-1 ',
        ),
      ]);
      expect(payments.first.change, money(200));
      expect(payments[1].change, money(0));
      expect(payments.last.reference, 'receipt-1');
      expect(payments.clear, throwsUnsupportedError);
    });
  }

  final currency = Currency('USD', 2);
  Money money(int minor) => Money(minor, currency);
  PaymentInput cash(int applied, {int? received}) => PaymentInput(
    kind: PaymentKind.cash,
    applied: money(applied),
    received: received == null ? null : money(received),
  );

  test('rejects insufficient, excessive, zero and negative tender', () {
    for (final inputs in [
      [cash(99)],
      [cash(101)],
      [cash(0)],
      [cash(-1)],
      [cash(100, received: 99)],
    ]) {
      expect(
        () => PaymentEngine.settle(money(100), inputs),
        throwsA(isA<PaymentException>()),
      );
    }
  });

  test('rejects currency mismatch and non-cash change', () {
    expect(
      () => PaymentEngine.settle(money(100), [
        PaymentInput(
          kind: PaymentKind.cash,
          applied: Money(100, Currency('EUR', 2)),
        ),
      ]),
      throwsA(isA<PaymentException>()),
    );
    expect(
      () => PaymentEngine.settle(money(100), [
        PaymentInput(
          kind: PaymentKind.creditCard,
          applied: money(100),
          received: money(101),
        ),
      ]),
      throwsA(isA<PaymentException>()),
    );
  });

  test('zero total is settled without artificial zero-value payments', () {
    expect(PaymentEngine.settle(money(0), []), isEmpty);
    expect(
      () => PaymentEngine.settle(money(0), [cash(0)]),
      throwsA(isA<PaymentException>()),
    );
  });

  test('bounds payment count and rejects multiple cash legs', () {
    expect(
      () => PaymentEngine.settle(money(100), [cash(50), cash(50)]),
      throwsA(isA<PaymentException>()),
    );
    expect(
      () => PaymentEngine.settle(money(33), List.generate(33, (_) => cash(1))),
      throwsA(isA<PaymentException>()),
    );
  });

  test('cash change at the signed integer limit never wraps', () {
    final payments = PaymentEngine.settle(money(1), [
      cash(1, received: 9223372036854775807),
    ]);
    expect(payments.single.change.minorUnits, 9223372036854775806);
  });
}
