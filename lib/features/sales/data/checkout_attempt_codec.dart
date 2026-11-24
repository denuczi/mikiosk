import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/money.dart';
import '../domain/checkout_attempt.dart';
import '../domain/sale_payments.dart';
import '../domain/sale_quote.dart';
import 'sale_record_mapper.dart';

/// Versioned representation of an in-flight sale. Use the same field mapping
/// as final history, so recovery cannot reinterpret current catalog/tax rules.
final class CheckoutAttemptCodec {
  const CheckoutAttemptCodec(this._db);

  final AppDatabase _db;
  static const _maxPayloadLength = 16 * 1024 * 1024;

  String encode(CheckoutAttempt attempt) {
    final id = attempt.id;
    final payload = jsonEncode({
      'schema': 1,
      'header': _values(
        SaleRecordMapper.header(
          id,
          attempt.createdAtUtcMs,
          attempt.quote.header,
        ).toColumns(false),
      ),
      'lines': [
        for (var i = 0; i < attempt.quote.lines.length; i++)
          _values(
            SaleRecordMapper.line(
              id,
              i,
              attempt.quote.lines[i],
            ).toColumns(false),
          ),
      ],
      'payments': [
        for (var i = 0; i < attempt.payments.length; i++)
          _values(
            SaleRecordMapper.payment(
              id,
              i,
              attempt.payments[i],
            ).toColumns(false),
          ),
      ],
    });
    if (payload.length > _maxPayloadLength) {
      throw const FormatException('Checkout snapshot too large');
    }
    return payload;
  }

  CheckoutAttempt decode(CheckoutAttemptRecord row) {
    if (row.payload.length > _maxPayloadLength) {
      throw const FormatException('Checkout snapshot too large');
    }
    final data = jsonDecode(row.payload) as Map<String, Object?>;
    if (data['schema'] != 1) {
      throw const FormatException('Unknown checkout snapshot version');
    }
    final stored = _db.saleRecords.map(data['header'] as Map<String, Object?>);
    if (stored.id != row.id ||
        stored.storeId != row.storeId ||
        stored.draftId != row.draftId ||
        stored.finalizedAt != row.createdAt) {
      throw const FormatException('Checkout snapshot scope mismatch');
    }
    final header = SaleRecordMapper.readHeader(stored);
    final lines = data['lines'] as List<Object?>;
    final payments = data['payments'] as List<Object?>;
    if (lines.length > 10000 || payments.length > PaymentEngine.maxPayments) {
      throw const FormatException('Checkout snapshot too large');
    }
    return CheckoutAttempt(
      id: row.id,
      createdAtUtcMs: row.createdAt,
      quote: SaleQuote(
        header: header,
        lines: [
          for (var i = 0; i < lines.length; i++)
            SaleRecordMapper.readLine(
              _db.saleLineRecords.map({
                'unit_cost_minor': null,
                ..._position(lines[i], row.id, i),
              }),
              header.currency,
            ),
        ],
      ),
      payments: [
        for (var i = 0; i < payments.length; i++)
          SaleRecordMapper.readPayment(
            _db.salePaymentRecords.map(_position(payments[i], row.id, i)),
            header.currency,
          ),
      ],
      confirmedCount: row.confirmedCount,
      replacesId: row.replacesId,
      customer: row.customerId == null
          ? null
          : (
              id: row.customerId!,
              name: row.customerName!,
              credit: Money(row.creditMinor!, header.currency),
            ),
    );
  }

  static Map<String, Object?> _position(Object? value, String id, int index) {
    final data = value as Map<String, Object?>;
    if (data['sale_id'] != id || data['position'] != index) {
      throw const FormatException('Invalid checkout snapshot order');
    }
    return data;
  }

  static Map<String, Object?> _values(Map<String, Object?> columns) => {
    for (final entry in columns.entries)
      entry.key: switch (entry.value) {
        Variable<int>(:final value) => value,
        Variable<String>(:final value) => value,
        _ => throw const FormatException('Unexpected checkout snapshot field'),
      },
  };
}
