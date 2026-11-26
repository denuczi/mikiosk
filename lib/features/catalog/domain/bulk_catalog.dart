import '../../../core/domain/money.dart';
import 'catalog_models.dart';

const bulkCatalogLimit = 2000;

enum BulkPriceMode { percentage, fixed }

/// Positive percentage magnitude; the caller supplies the explicit sign.
/// A dot or comma is a decimal separator, never a thousands separator.
int parsePercentageBasisPoints(String raw) {
  final match = RegExp(r'^(\d{1,5})(?:[.,](\d{1,2}))?$').firstMatch(raw);
  if (match == null) {
    throw const FormatException('Invalid percentage');
  }
  return int.parse(match.group(1)!) * 100 +
      int.parse((match.group(2) ?? '').padRight(2, '0'));
}

/// A signed change. Percentages use hundredths of a percent (basis points).
final class BulkPriceRule {
  const BulkPriceRule(this.mode, this.amount);

  final BulkPriceMode mode;
  final int amount;

  Money apply(Money price) {
    final old = BigInt.from(price.minorUnits);
    final BigInt result;
    if (mode == BulkPriceMode.percentage) {
      if (amount < -10000 || amount > 1000000) {
        throw const FormatException('Percentage outside supported range');
      }
      result =
          (old * (BigInt.from(10000) + BigInt.from(amount)) +
              BigInt.from(5000)) ~/
          BigInt.from(10000);
    } else {
      result = old + BigInt.from(amount);
    }
    if (result < BigInt.zero || result > (BigInt.one << 63) - BigInt.one) {
      throw const FormatException('Invalid resulting price');
    }
    return Money(result.toInt(), price.currency);
  }
}

final class BulkPriceLine {
  const BulkPriceLine(this.item, this.price);
  final CatalogItem item;
  final Money price;
}

final class BulkPricePlan {
  BulkPricePlan(this.revision, Iterable<BulkPriceLine> lines)
    : lines = List.unmodifiable(lines);
  final int revision;
  final List<BulkPriceLine> lines;
}

final class ImportProductRow {
  const ImportProductRow(this.number, this.input);
  final int number;
  final ProductInput input;
}

enum ImportProblem { invalid, duplicateName, duplicateBarcode }

final class ImportProductLine {
  const ImportProductLine(this.row, {this.item, this.problem});
  final ImportProductRow row;
  final CatalogItem? item;
  final ImportProblem? problem;
}

final class BulkImportPlan {
  BulkImportPlan(this.revision, Iterable<ImportProductLine> lines)
    : lines = List.unmodifiable(lines);
  final int revision;
  final List<ImportProductLine> lines;
  bool get canApply =>
      lines.isNotEmpty &&
      lines.every((line) => line.problem == null && line.item != null);
}

abstract interface class BulkCatalogRepository {
  Currency get currency;
  Future<BulkPricePlan> previewPrices(String? categoryId, BulkPriceRule rule);
  Future<int> applyPrices(BulkPricePlan plan);
  Future<BulkImportPlan> previewImport(List<ImportProductRow> rows);
  Future<int> applyImport(BulkImportPlan plan);
}
