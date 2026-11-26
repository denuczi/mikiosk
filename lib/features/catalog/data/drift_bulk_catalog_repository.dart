import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/commercial_audit.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/money.dart';
import '../domain/bulk_catalog.dart';
import '../domain/catalog_commands.dart';
import '../domain/catalog_models.dart';
import 'drift_catalog_repository.dart';

/// Bulk operations share the existing catalog constraints and price triggers.
/// Preview is read-only; confirmation uses the same catalog revision and epoch.
final class DriftBulkCatalogRepository implements BulkCatalogRepository {
  const DriftBulkCatalogRepository(
    this._db,
    this._catalog,
    this._commands,
    this.currency,
    this._epoch,
    this._deviceId,
    this._clock, {
    required this._access,
  });
  final CommercialAccess _access;

  final AppDatabase _db;
  final DriftCatalogRepository _catalog;
  final CatalogCommands _commands;
  @override
  final Currency currency;
  final int _epoch;
  final String _deviceId;
  final Clock _clock;

  Future<int> _revision() async {
    await requireCurrencyEpoch(_db, _epoch);
    return (await _db
            .customSelect('SELECT revision FROM catalog_selection_revision')
            .getSingle())
        .read<int>('revision');
  }

  Future<void> _requireRevision(int expected) async {
    if (await _revision() != expected) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
  }

  void _requireCount(int count) {
    if (count < 1 || count > bulkCatalogLimit) {
      throw const FormatException('Invalid bulk operation size');
    }
  }

  @override
  Future<BulkPricePlan> previewPrices(String? categoryId, BulkPriceRule rule) =>
      _db.transaction(() async {
        _access.require(AccessAction.manageCatalog);
        final revision = await _revision();
        final lines = <BulkPriceLine>[];
        var offset = 0;
        var total = 0;
        while (true) {
          _access.require(AccessAction.manageCatalog);
          final query = CatalogPageQuery(
            scope: CatalogPageScope.live,
            categoryId: categoryId,
            offset: offset,
            limit: 100,
          );
          final List<CatalogItem> items;
          if (offset == 0) {
            final page = await _catalog.readPage(query);
            total = page.total;
            if (total > bulkCatalogLimit) {
              throw const FormatException('Select a smaller category');
            }
            items = page.items;
          } else {
            items = await _catalog.readPageItems(query);
          }
          for (final item in items) {
            if (item.price.currency != currency) {
              throw const CatalogException(CatalogErrorCode.staleRecord);
            }
            final next = rule.apply(item.price);
            if (next != item.price) {
              lines.add(BulkPriceLine(item, next));
            }
          }
          offset += items.length;
          if (offset == total) break;
          if (offset > total) {
            throw StateError('Catalog page changed');
          }
          if (items.isEmpty) {
            throw StateError('Catalog page changed');
          }
        }
        return BulkPricePlan(revision, lines);
      });

  @override
  Future<int> applyPrices(BulkPricePlan plan) => _db.transaction(() async {
    _access.require(AccessAction.manageCatalog);
    _requireCount(plan.lines.length);
    await _requireRevision(plan.revision);
    _access.require(AccessAction.manageCatalog);
    final actor = _access.captureActor(AccessAction.manageCatalog);
    final ids = <String>{};
    final stamp = _clock.nowUtc().millisecondsSinceEpoch;
    for (final line in plan.lines) {
      if (!ids.add(line.item.id) ||
          line.price.currency != currency ||
          line.item.price.currency != currency ||
          line.price.minorUnits < 0 ||
          line.price == line.item.price) {
        throw const CatalogException(CatalogErrorCode.invalidPrice);
      }
      final changed =
          await (_db.update(_db.catalogProducts)..where(
                (p) =>
                    p.id.equals(line.item.id) &
                    p.deletedAt.isNull() &
                    p.rowVersion.equals(line.item.rowVersion) &
                    p.priceMinor.equals(line.item.price.minorUnits) &
                    p.currencyCode.equals(currency.code) &
                    p.currencyFractionDigits.equals(currency.fractionDigits),
              ))
              .write(
                CatalogProductsCompanion(
                  priceMinor: Value(line.price.minorUnits),
                  updatedAt: Value(stamp),
                  deviceId: Value(_deviceId),
                  rowVersion: Value(line.item.rowVersion + 1),
                ),
              );
      if (changed != 1) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
    }
    await recordCommercialEvent(
      _db,
      kind: 'bulk_prices',
      resourceId: '${plan.revision}',
      actor: actor?.snapshot,
      occurredAt: stamp,
    );
    return plan.lines.length;
  });

  // Scan each historical index once in bounded keyset pages. Only retain
  // matches against the incoming file, not the entire existing catalog.
  Future<Set<String>> _matches(
    Set<String> candidates, {
    required bool barcodes,
  }) async {
    final matches = <String>{};
    if (candidates.isEmpty) {
      return matches;
    }
    final table = barcodes ? 'catalog_barcodes' : 'catalog_products';
    final column = barcodes ? 'value' : 'name';
    var after = '';
    while (true) {
      final rows = await _db
          .customSelect(
            'SELECT id, $column AS candidate FROM $table WHERE id > ? ORDER BY id LIMIT 200',
            variables: [Variable.withString(after)],
          )
          .get();
      if (rows.isEmpty) break;
      for (final row in rows) {
        final value = row.read<String>('candidate');
        final key = barcodes ? value : value.trim().toLowerCase();
        if (candidates.contains(key)) {
          matches.add(key);
        }
      }
      if (matches.length == candidates.length || rows.length < 200) break;
      after = rows.last.read<String>('id');
    }
    return matches;
  }

  Future<bool> _categoryExists(String? id) async {
    if (id == null) {
      return true;
    }
    final row = await _db
        .customSelect(
          'SELECT 1 FROM catalog_categories WHERE id = ? AND deleted_at IS NULL',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    return row != null;
  }

  @override
  Future<BulkImportPlan> previewImport(List<ImportProductRow> rows) =>
      _db.transaction(() async {
        _access.require(AccessAction.manageCatalog);
        _requireCount(rows.length);
        final revision = await _revision();
        final names = <String, int>{};
        final barcodes = <String, int>{};
        for (final row in rows) {
          final name = row.input.name.trim().toLowerCase();
          final barcode = row.input.barcode?.trim() ?? '';
          names.update(name, (n) => n + 1, ifAbsent: () => 1);
          if (barcode.isNotEmpty) {
            barcodes.update(barcode, (n) => n + 1, ifAbsent: () => 1);
          }
        }
        final knownNames = await _matches(names.keys.toSet(), barcodes: false);
        final knownCodes = await _matches(
          barcodes.keys.toSet(),
          barcodes: true,
        );
        final categories = <String?, bool>{};
        final lines = <ImportProductLine>[];
        for (final row in rows) {
          try {
            final item = _commands.prepareNewItem(row.input);
            final categoryOk =
                categories[item.categoryId] ??
                await _categoryExists(item.categoryId);
            categories[item.categoryId] = categoryOk;
            final name = item.name.toLowerCase();
            final problem = !categoryOk
                ? ImportProblem.invalid
                : (barcodes[item.barcode] ?? 0) > 1 ||
                      knownCodes.contains(item.barcode)
                ? ImportProblem.duplicateBarcode
                : (names[name] ?? 0) > 1 || knownNames.contains(name)
                ? ImportProblem.duplicateName
                : null;
            lines.add(ImportProductLine(row, item: item, problem: problem));
          } on CatalogException {
            lines.add(ImportProductLine(row, problem: ImportProblem.invalid));
          }
        }
        return BulkImportPlan(revision, lines);
      });

  @override
  Future<int> applyImport(BulkImportPlan plan) => _db.transaction(() async {
    _access.require(AccessAction.manageCatalog);
    _requireCount(plan.lines.length);
    if (!plan.canApply) {
      throw const FormatException('Invalid import plan');
    }
    await _requireRevision(plan.revision);
    final names = <String>{};
    final codes = <String>{};
    final items = <CatalogItem>[];
    for (final line in plan.lines) {
      // Revalidate the original input instead of trusting preview data.
      final item = _commands.prepareNewItem(line.row.input);
      final code = item.barcode;
      if (item.price.currency != currency ||
          !names.add(item.name.toLowerCase()) ||
          (code != null && !codes.add(code))) {
        throw const CatalogException(CatalogErrorCode.staleRecord);
      }
      items.add(item);
    }
    if ((await _matches(names, barcodes: false)).isNotEmpty ||
        (await _matches(codes, barcodes: true)).isNotEmpty) {
      throw const CatalogException(CatalogErrorCode.staleRecord);
    }
    _access.require(AccessAction.manageCatalog);
    final actor = _access.captureActor(AccessAction.manageCatalog);
    final stamp = _clock.nowUtc().millisecondsSinceEpoch;
    for (final item in items) {
      await _catalog.insertItem(
        item,
        deviceId: _deviceId,
        timestampUtcMs: stamp,
      );
    }
    await recordCommercialEvent(
      _db,
      kind: 'bulk_import',
      resourceId: '${plan.revision}',
      actor: actor?.snapshot,
      occurredAt: stamp,
    );
    return items.length;
  });
}
