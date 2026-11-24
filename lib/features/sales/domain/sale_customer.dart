import '../../../core/domain/money.dart';

/// Frozen identity and receivable, never a payment or an external tender.
typedef SaleCustomer = ({String id, String name, Money credit});

Money payableTotal(Money total, Money? credit) {
  if (credit == null) return total;
  if (credit.currency != total.currency ||
      credit.minorUnits < 0 ||
      credit.minorUnits > total.minorUnits) {
    throw const FormatException('Invalid sale credit');
  }
  return total - credit;
}
