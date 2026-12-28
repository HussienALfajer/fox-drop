import 'package:customer/src/fox/loop.dart';
import 'package:flutter_test/flutter_test.dart';

// docs/performance/customer-app.md, problem 8.
void main() {
  for (final (refresh, steps) in [(120, 60), (60, 60)]) {
    testWidgets('on a $refresh Hz screen it moves $steps times a second', (
      tester,
    ) async {
      final loop = EndlessLoop(const Duration(seconds: 4));
      var moved = 0;
      loop.addListener(() => moved++);
      loop.run();
      await tester.pump();
      for (var frame = 0; frame < refresh; frame++) {
        await tester.pump(Duration(microseconds: 1000000 ~/ refresh));
      }
      expect(moved, closeTo(steps, 1));
      expect(loop.value, closeTo(0.25, 0.01));
      loop.dispose();
    });
  }

  testWidgets(
    'it stops where it is, asks for nothing, and goes on from there',
    (tester) async {
      final loop = EndlessLoop(const Duration(seconds: 1));
      loop.run();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      loop.stop();
      await tester.pump(const Duration(seconds: 5));
      expect(tester.binding.transientCallbackCount, 0);
      expect(loop.value, closeTo(0.3, 0.001));
      loop.run();
      await tester.pump();
      expect(loop.value, closeTo(0.3, 0.001));
      await tester.pump(const Duration(milliseconds: 100));
      expect(loop.value, closeTo(0.4, 0.001));
      loop.dispose();
    },
  );
}
