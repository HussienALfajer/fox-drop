import 'package:customer/src/still_fade.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Counts extends StatefulWidget {
  const _Counts();

  @override
  State<_Counts> createState() => _CountsState();
}

class _CountsState extends State<_Counts> {
  int count = 0;

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

Future<void> _pump(WidgetTester tester, double opacity) => tester.pumpWidget(
  Center(
    child: SizedBox.square(
      dimension: 100,
      child: StillFade(opacity: opacity, child: const _Counts()),
    ),
  ),
);

// docs/performance/customer-app.md: what is large fades as a still picture.
void main() {
  testWidgets('it is a picture while it fades, and itself when whole', (
    tester,
  ) async {
    SnapshotController still() =>
        tester.widget<SnapshotWidget>(find.byType(SnapshotWidget)).controller;
    bool moves() =>
        TickerMode.valuesOf(tester.element(find.byType(_Counts))).enabled;

    await _pump(tester, 0);
    expect((still().allowSnapshotting, moves()), (true, false));
    await _pump(tester, 0.5);
    expect((still().allowSnapshotting, moves()), (true, false));
    await _pump(tester, 1);
    expect((still().allowSnapshotting, moves()), (false, true));
    expect(tester.takeException(), isNull);
  });

  testWidgets('what is in it keeps its state from end to end', (tester) async {
    await _pump(tester, 1);
    final state = tester.state<_CountsState>(find.byType(_Counts))..count = 3;
    await _pump(tester, 0.4);
    await _pump(tester, 1);
    expect(tester.state(find.byType(_Counts)), same(state));
  });
}
