import '../../core/domain/money.dart';
import '../../core/domain/quantity.dart';

/// A lossless source value plus the existing localized PDF representation.
/// Excel never parses the display label.
final class DocumentValue {
  const DocumentValue(this.label, this.value, {this.unit});
  final String label;
  final Object? value;
  final QuantityUnit? unit;

  Currency? get currency => switch (value) {
    Money(:final currency) => currency,
    _ => null,
  };

  @override
  String toString() => label;
}
