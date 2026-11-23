import 'package:flutter_test/flutter_test.dart';
import 'package:kiosk_pos/features/taxes/domain/tax_rate_label.dart';

void main() {
  test(
    'exact tax labels show the configured rate, including fractional rates',
    () {
      expect(TaxRateLabel.format(2100, ','), '21');
      expect(TaxRateLabel.format(1050, ','), '10,5');
      expect(TaxRateLabel.format(1025, '.'), '10.25');
      expect(TaxRateLabel.format(0, ','), '0');
      expect(TaxRateLabel.format(10000, ','), '100');
      expect(() => TaxRateLabel.format(-1, ','), throwsRangeError);
    },
  );
}
