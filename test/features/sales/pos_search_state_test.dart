import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/sales/presentation/pos_search_state.dart';

void main() {
  testWidgets('only the latest text edit is applied', (tester) async {
    final state = PosSearchState();
    addTearDown(state.dispose);
    final applied = <String>[];
    state.schedule('rice', applied.add);
    await tester.pump(const Duration(milliseconds: 80));
    state.schedule(' milk ', applied.add);
    await tester.pump(const Duration(milliseconds: 140));
    expect(applied, ['milk']);
  });

  testWidgets('submission and disposal cancel delayed text edits', (
    tester,
  ) async {
    final state = PosSearchState();
    final applied = <String>[];
    state.schedule('old', applied.add);
    final before = state.revision;
    expect(state.beginSubmission(), greaterThan(before));
    await tester.pump(const Duration(milliseconds: 200));
    state.schedule('late', applied.add);
    state.dispose();
    await tester.pump(const Duration(milliseconds: 200));
    expect(applied, isEmpty);
  });
}
