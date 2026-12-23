import 'package:core_auth/core_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a failed read is an error at once, and is not repeated', (
    tester,
  ) async {
    var reads = 0;
    final provider = FutureProvider<int>((ref) async {
      reads += 1;
      throw StateError('no answer');
    });
    final container = appContainer();
    addTearDown(container.dispose);
    final read = container.listen(provider, (previous, next) {});
    await tester.pump(const Duration(minutes: 5));
    expect(read.read(), isA<AsyncError<int>>());
    expect(reads, 1);
  });

  testWidgets('readAgainOnFailure reads again until an answer, and no more', (
    tester,
  ) async {
    var reads = 0;
    final provider = FutureProvider<int>(
      (ref) => ref.readAgainOnFailure(() async {
        reads += 1;
        if (reads < 3) throw StateError('no answer');
        return reads;
      }),
    );
    final container = appContainer();
    addTearDown(container.dispose);
    final read = container.listen(provider, (previous, next) {});
    await tester.pump();
    expect(read.read(), isA<AsyncError<int>>());
    await tester.pump(const Duration(seconds: 29));
    expect(reads, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(read.read().value, 3);
    await tester.pump(const Duration(minutes: 5));
    expect(reads, 3);
  });

  testWidgets('a disposed read leaves no timer', (tester) async {
    final provider = FutureProvider.autoDispose<int>(
      (ref) => ref.readAgainOnFailure(() async => throw StateError('gone')),
    );
    final container = appContainer();
    container.listen(provider, (previous, next) {});
    await tester.pump();
    // A timer left behind fails the test.
    container.dispose();
  });
}
