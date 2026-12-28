import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:customer/src/home/parts.dart';
import 'package:customer/src/item/item_footer.dart';
import 'package:customer/src/item/item_photo.dart';
import 'package:customer/src/item/item_screen.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

/// How many pixels of [area] are far darker than the lightest ones: the words
/// that stand there.
Future<int> _ink(WidgetTester tester, Rect area) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final data = await tester.runAsync(() async {
    final image = await layer.toImage(area);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!;
  });
  var dark = 0;
  for (var i = 0; i < data!.lengthInBytes; i += 4) {
    if (data.getUint8(i) < 200) dark++;
  }
  return dark;
}

// D.19b: what a recording of the page's way in and out showed on 2026-12-28.
void main() {
  Future<Rect> openMenu(WidgetTester tester) async {
    await itemApp(
      tester,
      page: shamPage(
        items: [
          menuItem(shawarmaId, 'كباب', 18000, photoKey: 'menu/one.png'),
          for (var i = 0; i < 4; i++) menuItem(orderId(700 + i), 'صنف', 1000),
        ],
      ),
      open: null,
    );
    await tester.ensureVisible(itemRow(shawarmaId));
    await tester.pumpAndSettle();
    return tester.getRect(itemRow(orderId(701)));
  }

  testWidgets('the menu fades behind the photo, and is not gone at once', (
    tester,
  ) async {
    final other = await openMenu(tester);
    expect(await _ink(tester, other), greaterThan(0));
    await tester.tap(itemRow(shawarmaId));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(await _ink(tester, other), greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('the note, its count and its refusal stand over the keyboard', (
    tester,
  ) async {
    await itemApp(
      tester,
      page: shamPage(
        items: [menuItem(shawarmaId, 'كباب', 18000, photoKey: 'menu/one.png')],
      ),
    );
    await bringIn(tester, find.byKey(const Key('item-note')));
    await tester.tap(find.byKey(const Key('item-note')));
    tester.view.viewInsets = FakeViewPadding(
      bottom: 340 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final footer = tester.getRect(find.byType(ItemFooter));
    // The whole field, with a space under it.
    expect(
      tester.getRect(find.byType(FoxTextArea)).bottom,
      lessThanOrEqualTo(footer.top - 12),
    );
    // Each digit comes while the page is on its way.
    const number = '0944123456';
    for (var i = 1; i <= number.length; i++) {
      await tester.enterText(find.byType(EditableText), number.substring(0, i));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
    }
    await tester.pumpAndSettle();
    final why = tester.getRect(find.byType(BadNote));
    expect(why.bottom, lessThanOrEqualTo(footer.top));
    await tester.enterText(find.byType(EditableText), 'بدون بصل ' * 9);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.textContaining('بقي')).bottom,
      lessThanOrEqualTo(footer.top),
    );
  });

  testWidgets('the phone\'s bar has a ground over the whole photo', (
    tester,
  ) async {
    await itemApp(
      tester,
      page: shamPage(
        items: [menuItem(shawarmaId, 'كباب', 18000, photoKey: 'menu/one.png')],
      ),
    );
    final ground = tester.getRect(find.byType(PhotoShade));
    expect(ground.topLeft, Offset.zero);
    expect(ground.width, tester.getSize(find.byType(ItemScreen)).width);
  });

  testWidgets('the photo is there in the first frame of the way back', (
    tester,
  ) async {
    final app = await itemApp(
      tester,
      page: shamPage(
        items: [menuItem(shawarmaId, 'كباب', 18000, photoKey: 'menu/one.png')],
      ),
    );
    app.container.read(routerProvider).pop();
    await tester.pump();
    expect(find.byKey(const Key('item-flight')), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
