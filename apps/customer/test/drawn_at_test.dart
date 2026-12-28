import 'package:core_ui/core_ui.dart';
import 'package:customer/src/food/food_art.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/fox/order_fox.dart';
import 'package:customer/src/scenery/scenery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

// docs/performance/customer-app.md, problem 9: a drawing is laid out 340 wide
// and kept as a picture, which must not be larger than what is shown of it.
void main() {
  Future<double> drawn(
    WidgetTester tester,
    Widget child, {
    Type layer = FoxLayer,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: foxTheme(FoxApp.customer, Brightness.light),
        home: Center(child: child),
      ),
    );
    final drawing = tester.element(find.byType(layer).first);
    return MediaQuery.devicePixelRatioOf(drawing) /
        tester.view.devicePixelRatio;
  }

  testWidgets('so are the foods', (tester) async {
    final food = await drawn(
      tester,
      const SizedBox.square(dimension: 54, child: FoodArt(code: 'burger')),
      layer: VectorGraphic,
    );
    expect(food, closeTo(54 / 120, 0.001));
  });

  testWidgets('the fox of the home and the head in the bar are pictures of the '
      'size they are shown at', (tester) async {
    final home = await drawn(
      tester,
      const SizedBox(
        width: 400,
        height: 260,
        child: HomeSky(scene: FoxScene.noon, small: false),
      ),
    );
    final shown = tester.getSize(find.byType(Fox)).width;
    expect(home, closeTo(shown / 340, 0.001));
    final head = await drawn(
      tester,
      const SizedBox.square(dimension: 36, child: OrderHead(OrderStage.riding)),
    );
    expect(head, lessThan(0.2));
    expect(head, greaterThanOrEqualTo(36 / 340));
    await tester.pumpWidget(const SizedBox());
  });
}
