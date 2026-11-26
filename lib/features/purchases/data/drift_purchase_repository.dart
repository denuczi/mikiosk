import 'package:mikiosk/features/access/domain/commercial_access.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:drift/drift.dart';

import '../../../core/data/commercial_audit.dart';
import '../../../core/data/app_database.dart';
import '../../../core/data/currency_epoch.dart';
import '../../../core/domain/clock.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/quantity.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/purchase.dart';

final class DriftPurchaseRepository implements PurchaseRepository {
  const DriftPurchaseRepository(
    this._db,
    this._store,
    this._clock, {
    required this._access,
  });
  final CommercialAccess _access;
  final AppDatabase _db;
  final StoreConfiguration _store;
  final Clock _clock;
  static const pageSize = 30;
  int get _now => _clock.nowUtc().millisecondsSinceEpoch;

  @override
  Future<List<Supplier>> suppliers({
    required String search,
    required int offset,
    required bool archived,
  }) async {
    _access.require(AccessAction.managePurchases);
    if (offset < 0 || search.length > 120) {
      throw RangeError('Invalid supplier page');
    }
    final rows = await _db
        .customSelect(
          'SELECT * FROM procurement_suppliers WHERE store_id=? AND archived_at IS ${archived ? 'NOT ' : ''}NULL '
          'AND (instr(lower(name),lower(?))>0 OR instr(lower(reference),lower(?))>0) '
          'ORDER BY name COLLATE NOCASE,id LIMIT ? OFFSET ?',
          variables: [
            Variable.withString(_store.id),
            Variable.withString(search),
            Variable.withString(search),
            Variable.withInt(pageSize),
            Variable.withInt(offset),
          ],
        )
        .get();
    return rows
        .map(
          (r) => Supplier(
            id: r.read<String>('id'),
            name: r.read<String>('name'),
            contact: r.read<String>('contact'),
            reference: r.read<String>('reference'),
            revision: r.read<int>('revision'),
            archived: r.readNullable<int>('archived_at') != null,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveSupplier(Supplier supplier) async {
    _access.require(AccessAction.managePurchases);
    final name = supplier.name.trim();
    if (name.isEmpty ||
        name.length > 120 ||
        supplier.contact.length > 240 ||
        supplier.reference.length > 120 ||
        supplier.archived) {
      throw const FormatException('Invalid supplier');
    }
    if (supplier.revision == 0) {
      await _db.customStatement(
        'INSERT INTO procurement_suppliers (id,store_id,name,contact,reference,revision) VALUES (?,?,?,?,?,1)',
        [
          supplier.id,
          _store.id,
          name,
          supplier.contact.trim(),
          supplier.reference.trim(),
        ],
      );
    } else {
      final count = await _db.customUpdate(
        'UPDATE procurement_suppliers SET name=?,contact=?,reference=?,revision=revision+1 WHERE id=? AND store_id=? AND revision=? AND archived_at IS NULL',
        variables: [
          Variable.withString(name),
          Variable.withString(supplier.contact.trim()),
          Variable.withString(supplier.reference.trim()),
          Variable.withString(supplier.id),
          Variable.withString(_store.id),
          Variable.withInt(supplier.revision),
        ],
      );
      if (count != 1) {
        throw StateError('Stale supplier');
      }
    }
  }

  @override
  Future<void> setArchived(Supplier supplier, bool archived) async {
    _access.require(AccessAction.managePurchases);
    final count = await _db.customUpdate(
      'UPDATE procurement_suppliers SET archived_at=?,revision=revision+1 WHERE id=? AND store_id=? AND revision=? AND archived_at IS ${archived ? '' : 'NOT '}NULL',
      variables: [
        Variable<int>(archived ? _now : null),
        Variable.withString(supplier.id),
        Variable.withString(_store.id),
        Variable.withInt(supplier.revision),
      ],
    );
    if (count != 1) {
      throw StateError('Stale supplier');
    }
  }

  @override
  Future<List<PurchaseRecord>> history({required int offset}) async {
    _access.require(AccessAction.managePurchases);
    if (offset < 0) {
      throw RangeError('Invalid receipt page');
    }
    final rows = await _db
        .customSelect(
          'SELECT * FROM procurement_receipts WHERE store_id=? ORDER BY recorded_at DESC,id DESC LIMIT ? OFFSET ?',
          variables: [
            Variable.withString(_store.id),
            Variable.withInt(pageSize),
            Variable.withInt(offset),
          ],
        )
        .get();
    return rows
        .map(
          (r) => PurchaseRecord(
            r.read<String>('id'),
            r.read<String>('supplier_name'),
            r.read<String>('reference'),
            Money(
              r.read<int>('total_minor'),
              Currency(
                r.read<String>('currency_code'),
                r.read<int>('fraction_digits'),
              ),
            ),
            r.read<int>('recorded_at'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<ReceivedLine>> details(String id) async {
    _access.require(AccessAction.managePurchases);
    final rows = await _db
        .customSelect(
          'SELECT l.*,r.currency_code,r.fraction_digits FROM procurement_lines l JOIN procurement_receipts r ON r.id=l.receipt_id WHERE r.store_id=? AND r.id=? ORDER BY l.product_name,l.product_id LIMIT 100',
          variables: [Variable.withString(_store.id), Variable.withString(id)],
        )
        .get();
    return rows
        .map((r) {
          final currency = Currency(
            r.read<String>('currency_code'),
            r.read<int>('fraction_digits'),
          );
          return ReceivedLine(
            r.read<String>('product_name'),
            ExactQuantity(
              r.read<int>('quantity_steps'),
              QuantityUnit.fromCode(r.read<String>('unit_code')),
            ),
            Money(r.read<int>('unit_cost_minor'), currency),
            Money(r.read<int>('total_minor'), currency),
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> receive(PurchaseDraft draft) => _db.transaction(() async {
    _access.require(AccessAction.managePurchases);
    await requireCurrencyEpoch(_db, _store.currencyEpoch);
    final pending = await _db
        .customSelect(
          "SELECT 1 FROM checkout_attempt_records WHERE store_id=? AND state='open' UNION ALL SELECT 1 FROM sale_return_attempts WHERE store_id=? AND state='open' LIMIT 1",
          variables: [
            Variable.withString(_store.id),
            Variable.withString(_store.id),
          ],
        )
        .getSingleOrNull();
    if (pending != null) {
      throw StateError('Resolve the pending commercial operation first');
    }
    if (draft.currency.code != _store.currencyCode) {
      throw StateError('Obsolete currency');
    }
    final supplier = await _db
        .customSelect(
          'SELECT name FROM procurement_suppliers WHERE id=? AND store_id=? AND revision=? AND archived_at IS NULL',
          variables: [
            Variable.withString(draft.supplier.id),
            Variable.withString(_store.id),
            Variable.withInt(draft.supplier.revision),
          ],
        )
        .getSingleOrNull();
    if (supplier == null) {
      throw StateError('Stale supplier');
    }
    _access.require(AccessAction.managePurchases);
    final actor = _access.captureActor(AccessAction.managePurchases);
    final timestamp = _now;
    // Unique receipt ID is the consumption key. A repeated submission fails
    // before any stock write, including a retry after an uncertain result.
    await _db.customStatement(
      'INSERT INTO procurement_receipts (id,store_id,supplier_id,supplier_name,reference,currency_code,fraction_digits,total_minor,recorded_at,device_id,update_cost) VALUES (?,?,?,?,?,?,?,?,?,?,?)',
      [
        draft.id,
        _store.id,
        draft.supplier.id,
        supplier.read<String>('name'),
        draft.reference.trim(),
        draft.currency.code,
        draft.currency.fractionDigits,
        draft.total.minorUnits,
        timestamp,
        _store.deviceId,
        draft.updateCost ? 1 : 0,
      ],
    );
    for (final line in draft.lines) {
      final product = line.product;
      final table = _db.catalogProducts;
      final current = await (_db.select(
        table,
      )..where((r) => r.id.equals(product.id))).getSingleOrNull();
      if (current == null ||
          current.deletedAt != null ||
          current.rowVersion != product.rowVersion ||
          current.unitCode != line.quantity.unit.code ||
          current.currencyCode != draft.currency.code ||
          current.currencyFractionDigits != draft.currency.fractionDigits) {
        throw StateError('Stale product');
      }
      final next = current.stockSteps + line.quantity.steps;
      if (next > 99999 * line.quantity.unit.scale) {
        throw RangeError('Stock limit');
      }
      final revision = current.rowVersion + 1;
      final count =
          await (_db.update(table)..where(
                (r) =>
                    r.id.equals(product.id) &
                    r.rowVersion.equals(current.rowVersion) &
                    r.deletedAt.isNull(),
              ))
              .write(
                CatalogProductsCompanion(
                  stockSteps: Value(next),
                  costMinor: draft.updateCost
                      ? Value(line.cost.minorUnits)
                      : const Value.absent(),
                  rowVersion: Value(revision),
                  updatedAt: Value(timestamp),
                  deviceId: Value(_store.deviceId),
                ),
              );
      if (count != 1) {
        throw StateError('Stale product');
      }
      final movement = await _db
          .customSelect(
            "SELECT id FROM inventory_movements WHERE product_id=? AND product_version=? AND kind='adjustment' AND previous_steps=? AND resulting_steps=? ORDER BY id DESC LIMIT 1",
            variables: [
              Variable.withString(product.id),
              Variable.withInt(revision),
              Variable.withInt(current.stockSteps),
              Variable.withInt(next),
            ],
          )
          .getSingle();
      final movementId = movement.read<int>('id');
      await _db.customStatement(
        "INSERT INTO inventory_adjustment_details (movement_id,operation,reason) VALUES (?,'receipt',?)",
        [
          movementId,
          draft.reference.trim().isEmpty
              ? draft.id
              : '${draft.reference.trim()} · ${draft.id}',
        ],
      );
      await _db.customStatement(
        'INSERT INTO procurement_lines (receipt_id,product_id,movement_id,product_name,unit_code,quantity_steps,unit_cost_minor,total_minor) VALUES (?,?,?,?,?,?,?,?)',
        [
          draft.id,
          product.id,
          movementId,
          current.name,
          current.unitCode,
          line.quantity.steps,
          line.cost.minorUnits,
          line.total.minorUnits,
        ],
      );
    }
    await recordCommercialEvent(
      _db,
      kind: 'purchase_received',
      resourceId: draft.id,
      actor: actor?.snapshot,
      occurredAt: timestamp,
    );
  });
}
