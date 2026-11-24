import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';

/// A historical acquisition cost, including explicit clearing of a known cost.
typedef ProductCostEntry = ({
  int id,
  Money? cost,
  QuantityUnit unit,
  int recordedAtUtcMs,
});

/// A recorded selling price, including an initial observed-price baseline.
typedef ProductPriceEntry = ({
  int id,
  Money price,
  QuantityUnit unit,
  int recordedAtUtcMs,
  bool isBaseline,
});
