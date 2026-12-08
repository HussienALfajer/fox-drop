import 'package:alchemist/alchemist.dart';
import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

// Every variant of the controls of wave 1 after the buttons: the pages
// «Chip», «Stepper» and «Field» of «Fox Drop · Components», in Arabic, right
// to left, light and dark. A forced `focused` field shows its outline but no
// caret (the caret needs the real focus). The images are compared with the
// Figma boards by the owner before they are locked.

enum _State { normal, pressed, focused, disabled, selected }

String _name(_State state) => state == _State.normal ? 'default' : state.name;

WidgetStatesController? _states(_State state) => switch (state) {
  _State.pressed => WidgetStatesController({WidgetState.pressed}),
  _State.focused => WidgetStatesController({WidgetState.focused}),
  _ => null,
};

Widget _themed(FoxColors colors, Widget child) => Theme(
  data: ThemeData(
    fontFamily: FoxTextStyles.titleMd.fontFamily,
    extensions: [colors],
  ),
  child: Directionality(
    textDirection: TextDirection.rtl,
    child: ColoredBox(color: colors.bgCanvas, child: child),
  ),
);

GoldenTestScenario _scenario(String name, Widget child) => GoldenTestScenario(
  name: name,
  child: Padding(padding: const EdgeInsets.all(FoxSpace.space8), child: child),
);

void _golden(String name, String file, Widget Function() build) {
  for (final (theme, colors) in [
    ('light', FoxColors.light),
    ('dark', FoxColors.dark),
  ]) {
    goldenTest(
      '$name, $theme',
      fileName: '${file}_$theme',
      builder: () => _themed(colors, build()),
    );
  }
}

TextEditingController _text(String text) => TextEditingController(text: text);

void main() {
  _golden(
    'Chips',
    'chips',
    () => GoldenTestGroup(
      columns: _State.values.length,
      children: [
        for (final size in FoxChipSize.values)
          for (final icon in [null, FoxIcons.heart])
            for (final state in _State.values)
              _scenario(
                'Chip · ${size.name}${icon == null ? '' : ' · icon'} · '
                '${_name(state)}',
                FoxChip(
                  label: 'مشاوي',
                  size: size,
                  icon: icon,
                  selected: state == _State.selected,
                  onPressed: state == _State.disabled ? null : () {},
                  statesController: _states(state),
                ),
              ),
        for (final state in _State.values)
          _scenario(
            'Option · ${_name(state)}',
            FoxOptionChip(
              label: 'جبنة إضافية',
              price: '+15 ₺',
              selected: state == _State.selected,
              onPressed: state == _State.disabled ? null : () {},
              statesController: _states(state),
            ),
          ),
        _scenario(
          'Option · no price',
          FoxOptionChip(label: 'حجم كبير', onPressed: () {}),
        ),
      ],
    ),
  );

  _golden(
    'Quantity stepper',
    'stepper',
    () => GoldenTestGroup(
      columns: 6,
      children: [
        for (final size in FoxQuantityStepperSize.values)
          for (final (state, quantity, plus) in [
            ('default', 2, null),
            ('pressed', 2, WidgetState.pressed),
            ('focused', 2, WidgetState.focused),
            ('disabled', 2, null),
            ('min', 1, null),
            ('max', 10, null),
          ])
            _scenario(
              '${size.name} · $state',
              FoxQuantityStepper(
                quantity: quantity,
                max: 10,
                size: size,
                incrementLabel: 'زيادة',
                decrementLabel: 'إنقاص',
                removeLabel: 'حذف',
                onIncrement: state == 'disabled' ? null : () {},
                onDecrement: state == 'disabled' ? null : () {},
                onRemove: state == 'disabled' ? null : () {},
                incrementStatesController: plus == null
                    ? null
                    : WidgetStatesController({plus}),
              ),
            ),
      ],
    ),
  );

  _golden(
    'Fields',
    'fields',
    () => GoldenTestGroup(
      columns: 2,
      children: [
        for (final state in ['default', 'focused', 'disabled', 'filled'])
          _scenario(
            'Search · $state',
            SizedBox(
              width: 328,
              child: FoxSearchField(
                clearLabel: 'مسح',
                placeholder: 'ابحث عن مطعم أو طبق',
                controller: state == 'filled' ? _text('شاورما') : null,
                enabled: state != 'disabled',
                statesController: _states(
                  state == 'focused' ? _State.focused : _State.normal,
                ),
              ),
            ),
          ),
        for (final lines in FoxTextFieldLines.values)
          for (final state in [
            'default',
            'focused',
            'disabled',
            'filled',
            'error',
            'helper',
          ])
            _scenario(
              'Text · ${lines.name} · $state',
              SizedBox(
                width: 328,
                child: FoxTextField(
                  label: lines == FoxTextFieldLines.single
                      ? 'اسم المستلم'
                      : 'ملاحظة للمطعم',
                  placeholder: lines == FoxTextFieldLines.single
                      ? 'الاسم كما يظهر على الباب'
                      : 'مثال: بدون بصل',
                  lines: lines,
                  helper: state == 'helper' || state == 'error'
                      ? 'يظهر للمطعم مع الطلب'
                      : null,
                  error: state == 'error' ? 'هذا الحقل مطلوب' : null,
                  controller: state == 'filled' || state == 'error'
                      ? _text('أحمد الحسين')
                      : null,
                  enabled: state != 'disabled',
                  statesController: _states(
                    state == 'focused' ? _State.focused : _State.normal,
                  ),
                ),
              ),
            ),
        for (final state in [
          'default',
          'focused',
          'disabled',
          'filled',
          'error',
        ])
          _scenario(
            'Amount · $state',
            SizedBox(
              width: 328,
              child: FoxAmountField(
                caption: 'المبلغ المستلم',
                currency: '₺',
                placeholder: '0',
                helper: 'المطلوب 1250',
                error: state == 'error' ? 'أقل من المطلوب بـ 50' : null,
                controller: state == 'filled'
                    ? _text('1250')
                    : state == 'error'
                    ? _text('1200')
                    : null,
                enabled: state != 'disabled',
                statesController: _states(
                  state == 'focused' ? _State.focused : _State.normal,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
