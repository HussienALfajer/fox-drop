import 'package:customer/src/home/text_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// docs/performance/customer-app.md, problem 6: a kept size must never be the
// size of something else.
void main() {
  testWidgets('a size is kept for the same words only', (tester) async {
    const style = TextStyle(fontSize: 20, height: 1);
    Future<Size> size({
      String text = 'one two',
      TextStyle style = style,
      double scale = 1,
      double width = double.infinity,
      int lines = 1,
    }) async {
      late Size size;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) {
                size = textSize(
                  context,
                  text,
                  style,
                  width: width,
                  lines: lines,
                );
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return size;
    }

    final first = await size();
    expect(await size(), first);
    expect((await size(text: 'one two three')).width, greaterThan(first.width));
    expect(
      (await size(style: style.copyWith(fontSize: 30))).height,
      greaterThan(first.height),
    );
    expect((await size(scale: 2)).height, 2 * first.height);
    expect((await size(width: 90, lines: 2)).height, 2 * first.height);
    expect((await size(width: 90)).height, first.height);
    expect(await size(), first);
  });
}
