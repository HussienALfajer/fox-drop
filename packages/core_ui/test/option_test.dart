import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _price = '\u2066+150 ₺\u2069';

FoxOption _option({
  String label = 'نصف كيلو',
  bool chosen = false,
  bool several = false,
  String? price,
  String? reason,
  bool off = false,
  VoidCallback? onPressed,
}) => FoxOption(
  label: label,
  chosen: chosen,
  several: several,
  price: price,
  reason: reason,
  onPressed: off ? null : onPressed ?? () {},
);

List<Widget> _states() => [
  for (final several in [false, true]) ...[
    _option(several: several),
    _option(several: several, price: _price),
    _option(several: several, price: _price, chosen: true),
    _option(
      several: several,
      price: _price,
      off: true,
      reason: 'غير متوفر حالياً',
    ),
    _option(several: several, chosen: true, off: true),
    _option(
      several: several,
      label: longArabic,
      price: '\u2066+1150 ₺\u2069',
      chosen: true,
    ),
  ],
];

void main() {
  foxGolden('option', _states);
  foxGolden(
    'option_large',
    () => [
      for (final state in _states())
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: state,
          ),
        ),
    ],
  );

  testWidgets('the whole row is pressed', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      stage(_option(price: _price, onPressed: () => pressed++)),
    );
    final row = tester.getRect(find.byType(FoxOption));
    expect(row.width, 328);
    expect(row.height, greaterThanOrEqualTo(48));
    await tester.tapAt(row.centerLeft + const Offset(3, 0));
    await tester.tapAt(row.centerRight - const Offset(3, 0));
    expect(pressed, 2);
  });

  testWidgets('one that is not available takes no press', (tester) async {
    await tester.pumpWidget(
      stage(_option(off: true, reason: 'غير متوفر حالياً')),
    );
    await tester.tap(find.byType(FoxOption));
    final node = tester.getSemantics(find.bySemanticsLabel('نصف كيلو'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
  });

  testWidgets('a screen reader meets a radio button or a tick box, its price '
      'and its reason', (tester) async {
    await tester.pumpWidget(stage(_option(chosen: true, price: _price)));
    expect(
      tester.getSemantics(find.bySemanticsLabel('نصف كيلو')),
      isSemantics(
        label: 'نصف كيلو',
        value: _price,
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        isButton: false,
        hasTapAction: true,
      ),
    );
    await tester.pumpWidget(
      stage(
        _option(
          several: true,
          price: _price,
          off: true,
          reason: 'غير متوفر حالياً',
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('نصف كيلو')),
      isSemantics(
        value: '$_price، غير متوفر حالياً',
        hasCheckedState: true,
        isChecked: false,
        isInMutuallyExclusiveGroup: false,
        isEnabled: false,
        hasEnabledState: true,
      ),
    );
  });

  testWidgets('the name keeps its place when it is chosen', (tester) async {
    await tester.pumpWidget(stage(_option()));
    final before = tester.getTopRight(find.text('نصف كيلو'));
    await tester.pumpWidget(stage(_option(chosen: true)));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(find.text('نصف كيلو')), before);
  });

  testWidgets('a long name at 130% is whole beside its price', (tester) async {
    await tester.pumpWidget(
      stage(
        // As high as it needs: the test's letters are wide.
        SingleChildScrollView(
          child: _option(label: longArabic, price: '\u2066+1150 ₺\u2069'),
        ),
        textScale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
    final name = tester.getRect(find.text(longArabic));
    final price = tester.getRect(find.text('\u2066+1150 ₺\u2069'));
    expect(name.overlaps(price), isFalse);
    expect(price.right, lessThan(name.left));
  });
}
