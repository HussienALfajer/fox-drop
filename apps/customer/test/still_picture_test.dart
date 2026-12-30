import 'package:customer/src/still_picture.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

Future<void> _pump(WidgetTester tester, Color color, {required bool still}) =>
    tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: const Key('all'),
          child: SizedBox.square(
            dimension: 20,
            // As a page that shrinks.
            child: Transform.scale(
              scale: 0.5,
              child: StillPicture(
                still: still,
                // A list has a layer of its own, as this has.
                child: RepaintBoundary(child: ColoredBox(color: color)),
              ),
            ),
          ),
        ),
      ),
    );

/// What is seen in the middle and in the corner.
Future<(Color, Color)> _seen(WidgetTester tester) async {
  final all = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('all')),
  );
  return (await tester.runAsync(() async {
    final image = await all.toImage();
    final bytes = (await image.toByteData())!;
    Color at(int x, int y) {
      final i = (y * image.width + x) * 4;
      return Color.fromARGB(
        bytes.getUint8(i + 3),
        bytes.getUint8(i),
        bytes.getUint8(i + 1),
        bytes.getUint8(i + 2),
      );
    }

    final seen = (at(10, 10), at(1, 1));
    image.dispose();
    return seen;
  }))!;
}

// docs/performance/customer-app.md, problem 1.
void main() {
  testWidgets('it is taken once, at its place, and gone when it ends', (
    tester,
  ) async {
    const nothing = Color(0x00000000);
    await _pump(tester, _red, still: false);
    expect(await _seen(tester), (_red, nothing));
    await _pump(tester, _red, still: true);
    expect(await _seen(tester), (_red, nothing));
    await _pump(tester, _blue, still: true);
    expect(await _seen(tester), (_red, nothing));
    await _pump(tester, _blue, still: false);
    expect(await _seen(tester), (_blue, nothing));
  });
}
