import '../../../core/domain/quantity.dart';
import '../domain/sale_return.dart';

/// Ephemeral selection for a single return. Monetary allocation is shared
/// with the repository; only a persisted plan can authorize a refund.
final class SaleReturnSelection {
  SaleReturnSelection(this.state, {required bool cancellation}) {
    if (cancellation) selectAll(true);
  }

  final SaleReturnState state;
  final Set<int> _selected = {};
  final Map<int, String> _quantities = {};
  final Map<int, bool> _restock = {};

  bool get hasSelection => _selected.isNotEmpty;
  bool get hasStockDestinations => _selected.every(_restock.containsKey);
  bool contains(int position) => _selected.contains(position);
  bool? restock(int position) => _restock[position];

  void selectAll(bool selected) {
    _selected.clear();
    if (selected) {
      for (var i = 0; i < state.sale.quote.lines.length; i++) {
        if (state.remaining(i) > 0) _selected.add(i);
      }
    }
  }

  void setSelected(int position, bool selected) {
    if (selected && state.remaining(position) > 0) {
      _selected.add(position);
    } else {
      _selected.remove(position);
    }
  }

  void setQuantity(int position, String value) => _quantities[position] = value;
  void setRestock(int position, bool value) => _restock[position] = value;
  void restockSelected(bool value) {
    for (final position in _selected) {
      setRestock(position, value);
    }
  }

  String quantity(int position) =>
      _quantities[position] ??
      ExactQuantity(
        state.remaining(position),
        state.sale.quote.lines[position].unit,
      ).toDecimalString();

  int _steps(int position) {
    final line = state.sale.quote.lines[position];
    final steps = ExactQuantity.parse(quantity(position), line.unit).steps;
    if (steps <= 0 || steps > state.remaining(position)) {
      throw const SaleReturnException(SaleReturnFailure.invalidSelection);
    }
    return steps;
  }

  int? totalMinor() {
    if (!hasSelection) return null;
    var total = 0;
    try {
      for (final position in _selected) {
        final amounts = ReturnAllocation.lineAmounts(
          state.sale.quote.lines[position],
          state.progress[position]?.quantity ?? 0,
          _steps(position),
        );
        total += amounts.netMinor + amounts.taxMinor;
      }
      return total;
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    } on SaleReturnException {
      return null;
    }
  }

  List<ReturnSelection> validatedSelections({int? maximumRefundMinor}) {
    final total = totalMinor();
    if (total == null || !hasStockDestinations) {
      throw const SaleReturnException(SaleReturnFailure.invalidSelection);
    }
    if (maximumRefundMinor != null && total > maximumRefundMinor) {
      throw const SaleReturnException(SaleReturnFailure.insufficientCash);
    }
    return [
      for (final position in _selected)
        (
          position: position,
          quantity: _steps(position),
          restock: _restock[position]!,
        ),
    ];
  }
}
