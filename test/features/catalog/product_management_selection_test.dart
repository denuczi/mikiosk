import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/catalog/domain/catalog_models.dart';
import 'package:mikiosk/features/catalog/presentation/product_management_selection.dart';

CatalogItem _item(String id) => CatalogItem(
  id: id,
  name: id,
  price: Money(100, Currency('USD', 2)),
  categoryId: null,
  barcode: null,
  isActive: true,
  rowVersion: 1,
);

void main() {
  test(
    'matching-all selection retains revision and count without loading rows',
    () {
      final selection = ProductManagementSelection();
      final first = _item('first');
      final page = CatalogPage(items: [first], total: 50000, revision: 42);
      selection.toggle(first);
      expect(selection.items, [first]);
      selection.selectAll(page);
      expect(selection.allSelected, isTrue);
      expect(selection.count, 50000);
      expect(selection.revision, 42);
      expect(selection.items, isEmpty);
      expect(selection.contains('off-page'), isTrue);
      selection.toggle(first);
      expect(selection.count, 50000);
      selection.clear();
      expect(selection.count, 0);
      expect(selection.revision, isNull);
    },
  );

  test(
    'page toggle replaces partial selection and clearing resets the snapshot',
    () {
      final selection = ProductManagementSelection();
      final first = _item('first');
      final second = _item('second');
      final page = CatalogPage(items: [first, second], total: 2);
      selection.toggle(first);
      expect(selection.pageSelected(page), isFalse);
      selection.togglePage(page);
      expect(selection.pageSelected(page), isTrue);
      expect(selection.items, [first, second]);
      selection.togglePage(page);
      expect(selection.count, 0);
      selection.selectAll(page);
      selection.togglePage(page);
      expect(selection.allSelected, isFalse);
      expect(selection.count, 0);
    },
  );
}
