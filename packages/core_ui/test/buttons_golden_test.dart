import 'package:alchemist/alchemist.dart';
import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Every variant of the four sets of the «Button» page of «Fox Drop ·
// Components», in Arabic, right to left, light and dark. The images are
// compared with the Figma boards by the owner before they are locked.

enum _State { normal, pressed, focused, disabled, loading }

VoidCallback? _onPressed(_State state) =>
    state == _State.disabled ? null : () {};

WidgetStatesController? _states(_State state) => switch (state) {
  _State.pressed => WidgetStatesController({WidgetState.pressed}),
  _State.focused => WidgetStatesController({WidgetState.focused}),
  _ => null,
};

String _name(_State state) => state == _State.normal ? 'default' : state.name;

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

// Room for the focus ring around each variant.
GoldenTestScenario _scenario(String name, Widget child) => GoldenTestScenario(
  name: name,
  child: Padding(padding: const EdgeInsets.all(FoxSpace.space8), child: child),
);

void main() {
  for (final (theme, colors) in [
    ('light', FoxColors.light),
    ('dark', FoxColors.dark),
  ]) {
    group(theme, () {
      goldenTest(
        'Button, $theme',
        fileName: 'button_$theme',
        builder: () => _themed(
          colors,
          GoldenTestGroup(
            columns: _State.values.length,
            children: [
              for (final tone in FoxButtonTone.values)
                for (final size in FoxButtonSize.values)
                  for (final state in _State.values)
                    _scenario(
                      '${tone.name} · ${size.name} · ${_name(state)}',
                      FoxButton(
                        label: 'تأكيد الطلب',
                        onPressed: _onPressed(state),
                        tone: tone,
                        size: size,
                        loading: state == _State.loading,
                        statesController: _states(state),
                      ),
                    ),
              // With the icon (the boolean «Show icon»).
              for (final tone in FoxButtonTone.values)
                _scenario(
                  '${tone.name} · md · icon',
                  FoxButton(
                    label: 'إضافة',
                    onPressed: () {},
                    tone: tone,
                    size: FoxButtonSize.md,
                    icon: FoxIcons.plus,
                  ),
                ),
              for (final state in [_State.pressed, _State.disabled])
                _scenario(
                  'text · md · icon · ${_name(state)}',
                  FoxButton(
                    label: 'إضافة',
                    onPressed: _onPressed(state),
                    tone: FoxButtonTone.text,
                    size: FoxButtonSize.md,
                    icon: FoxIcons.plus,
                    statesController: _states(state),
                  ),
                ),
            ],
          ),
        ),
      );

      goldenTest(
        'Price button, $theme',
        fileName: 'price_button_$theme',
        builder: () => _themed(
          colors,
          GoldenTestGroup(
            columns: 2,
            children: [
              for (final state in _State.values)
                for (final tone in FoxPriceButtonTone.values)
                  _scenario(
                    '${tone.name} · ${_name(state)}',
                    SizedBox(
                      width: 328,
                      child: FoxPriceButton(
                        label: 'إرسال الطلب',
                        amount: '250 ₺',
                        onPressed: _onPressed(state),
                        tone: tone,
                        loading: state == _State.loading,
                        statesController: _states(state),
                      ),
                    ),
                  ),
              // With the count (the boolean «Show count»).
              for (final state in [_State.normal, _State.disabled])
                for (final tone in FoxPriceButtonTone.values)
                  _scenario(
                    '${tone.name} · count · ${_name(state)}',
                    SizedBox(
                      width: 328,
                      child: FoxPriceButton(
                        label: 'إرسال الطلب',
                        amount: '1,250 ₺',
                        count: '2',
                        onPressed: _onPressed(state),
                        tone: tone,
                      ),
                    ),
                  ),
            ],
          ),
        ),
      );

      goldenTest(
        'Icon button, $theme',
        fileName: 'icon_button_$theme',
        builder: () => _themed(
          colors,
          GoldenTestGroup(
            columns: 4,
            children: [
              for (final tone in FoxIconButtonTone.values)
                for (final size in FoxIconButtonSize.values)
                  for (final state in _State.values)
                    if (state != _State.loading)
                      _scenario(
                        '${tone.name} · ${size.name} · ${_name(state)}',
                        FoxIconButton(
                          icon: FoxIcons.plus,
                          semanticLabel: 'إضافة',
                          onPressed: _onPressed(state),
                          tone: tone,
                          size: size,
                          statesController: _states(state),
                        ),
                      ),
            ],
          ),
        ),
      );

      goldenTest(
        'Link, $theme',
        fileName: 'link_$theme',
        builder: () => _themed(
          colors,
          GoldenTestGroup(
            columns: 4,
            children: [
              for (final kind in FoxLinkKind.values)
                for (final state in _State.values)
                  if (state != _State.loading)
                    _scenario(
                      '${kind.name} · ${_name(state)}',
                      FoxLink(
                        label: 'تغيير',
                        onPressed: _onPressed(state),
                        kind: kind,
                        statesController: _states(state),
                      ),
                    ),
              _scenario(
                'standalone · no chevron',
                FoxLink(label: 'عرض الكل', onPressed: () {}, chevron: null),
              ),
            ],
          ),
        ),
      );
    });
  }
}
