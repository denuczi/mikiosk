import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/sales/presentation/pos_checkout_flow.dart';

CashAccess _cash({
  bool closed = false,
  bool pending = false,
  String? refund,
  bool otherCurrency = false,
}) {
  final base = Currency('USD', 2);
  return (
    baseCurrency: base,
    openCurrency: closed
        ? null
        : otherCurrency
        ? Currency('ARS', 2)
        : base,
    sessionOpenedAt: closed ? null : 1,
    availableMinor: 1000,
    pendingReturnSaleId: refund,
    pendingCheckout: pending,
  );
}

void main() {
  test(
    'new checkout requires matching cash currency and no pending operation',
    () async {
      for (final access in [
        _cash(closed: true),
        _cash(otherCurrency: true),
        _cash(pending: true),
        _cash(refund: 'sale'),
        _cash(),
      ]) {
        final allowed = await admitPosCheckout(
          recovery: false,
          isCurrent: () => true,
          readCash: () async => access,
        );
        expect(
          allowed,
          access.openCurrency == access.baseCurrency &&
              !access.pendingCheckout &&
              access.pendingReturnSaleId == null,
        );
      }
    },
  );

  test(
    'recovery does not require a new cash session but requires current access',
    () async {
      Future<CashAccess> unexpectedRead() async =>
          throw StateError('Recovery must not read cash');
      expect(
        await admitPosCheckout(
          recovery: true,
          isCurrent: () => true,
          readCash: unexpectedRead,
        ),
        isTrue,
      );
      expect(
        await admitPosCheckout(
          recovery: true,
          isCurrent: () => false,
          readCash: unexpectedRead,
        ),
        isFalse,
      );
    },
  );

  test(
    'revocation while cash preflight is waiting prevents opening checkout',
    () async {
      final gate = Completer<CashAccess>();
      var current = true;
      final result = admitPosCheckout(
        recovery: false,
        isCurrent: () => current,
        readCash: () => gate.future,
      );
      current = false;
      gate.complete(_cash());
      expect(await result, isFalse);
    },
  );
}
