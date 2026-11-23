import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/features/taxes/domain/tax_rule.dart';

void main() {
  const id = '00000000-0000-4000-8000-000000000001';
  TaxInput input({
    String name = 'VAT',
    TaxScope scope = TaxScope.order,
    String? targetId,
    int rate = 2100,
    TaxMode mode = TaxMode.included,
  }) => TaxInput(
    name: name,
    scope: scope,
    targetId: targetId,
    mode: mode,
    rateBasisPoints: rate,
  );

  test('0% exemption and 21% included tax remain exact basis points', () {
    final exempt = validateTax(input(rate: 0), id: id, rowVersion: 1);
    expect(exempt.rateBasisPoints, 0);
    final vat = validateTax(input(rate: 2100), id: id, rowVersion: 2);
    expect(vat.rateBasisPoints, 2100);
    expect(vat.mode, TaxMode.included);
    expect(vat.rowVersion, 2);
  });

  test(
    'name, percentage and target validation never write invalid settings',
    () {
      expect(
        () => validateTax(input(name: '   '), id: id, rowVersion: 1),
        throwsA(isA<TaxException>()),
      );
      expect(
        () => validateTax(input(rate: -1), id: id, rowVersion: 1),
        throwsA(isA<TaxException>()),
      );
      expect(
        () => validateTax(input(rate: 10001), id: id, rowVersion: 1),
        throwsA(isA<TaxException>()),
      );
      expect(
        () =>
            validateTax(input(scope: TaxScope.product), id: id, rowVersion: 1),
        throwsA(isA<TaxException>()),
      );
      expect(
        () => validateTax(
          input(scope: TaxScope.order, targetId: 'unexpected'),
          id: id,
          rowVersion: 1,
        ),
        throwsA(isA<TaxException>()),
      );
      expect(
        validateTax(
          input(scope: TaxScope.category, targetId: 'cat'),
          id: id,
          rowVersion: 1,
        ).targetId,
        'cat',
      );
    },
  );
}
