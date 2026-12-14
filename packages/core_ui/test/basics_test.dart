import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

BoxDecoration _decoration(WidgetTester tester, Finder of) =>
    tester
            .widgetList<DecoratedBox>(
              find.descendant(of: of, matching: find.byType(DecoratedBox)),
            )
            .first
            .decoration
        as BoxDecoration;

void main() {
  group('Thumb', () {
    testWidgets('without a photo it shows the bag icon', (tester) async {
      await pumpFox(tester, const FoxThumb(size: FoxThumbSize.md));
      final icon = tester.widget<FoxIcon>(find.byType(FoxIcon));
      expect(icon.icon, FoxIcons.bag);
      expect(tester.getSize(find.byType(FoxThumb)), const Size.square(64));
    });

    testWidgets('the extra large thumb is 108', (tester) async {
      await pumpFox(tester, const FoxThumb(size: FoxThumbSize.xl));
      expect(tester.getSize(find.byType(FoxThumb)), const Size.square(108));
    });

    testWidgets('its square corner sits at the bottom end', (tester) async {
      await pumpFox(tester, const FoxThumb());
      final radius = _decoration(
        tester,
        find.byType(FoxThumb),
      ).borderRadius!.resolve(TextDirection.rtl);
      expect(radius.bottomLeft, Radius.zero);
      expect(radius.bottomRight, const Radius.circular(FoxRadius.radiusSm));
    });
  });

  group('Avatar', () {
    testWidgets('the ring shows only when active', (tester) async {
      await pumpFox(tester, const FoxAvatar(initial: 'ش'));
      final plain = _decoration(tester, find.byType(FoxAvatar)).border!.top;
      expect(plain.color, colors.borderDefault);
      expect(plain.width, FoxStroke.strokeThin);

      await pumpFox(tester, const FoxAvatar(initial: 'ش', active: true));
      final ring = _decoration(tester, find.byType(FoxAvatar)).border!.top;
      expect(ring.color, colors.borderAccent);
      expect(ring.width, FoxStroke.strokeThick);
    });

    testWidgets('it is a circle of its size with the initial', (tester) async {
      await pumpFox(
        tester,
        const FoxAvatar(initial: 'ش', size: FoxAvatarSize.lg),
      );
      expect(tester.getSize(find.byType(FoxAvatar)), const Size.square(56));
      expect(
        _decoration(tester, find.byType(FoxAvatar)).shape,
        BoxShape.circle,
      );
      expect(find.text('ش'), findsOneWidget);
    });
  });

  group('Divider', () {
    for (final kind in FoxDividerKind.values) {
      testWidgets('${kind.name} keeps 1 px and the full width', (tester) async {
        await pumpFox(
          tester,
          SizedBox(width: 200, child: FoxDivider(kind: kind)),
        );
        expect(
          tester.getSize(find.byType(FoxDivider)),
          const Size(200, FoxStroke.strokeThin),
        );
      });
    }
  });
}
