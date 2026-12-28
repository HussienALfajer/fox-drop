import 'dart:async';
import 'dart:math' as math;

import 'package:core_api/core_api.dart' show Date;
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'profile.dart';

/// What the sheet answers: a day, or none when it was taken away.
typedef BirthdayChoice = ({Date? date});

/// The years of the wheel, from this one back, with null for the title between
/// the two centuries: nobody is asked to turn past years no customer has, and
/// the wheel opens near most of them.
List<int?> birthdayYears(Date today) => [
  for (var year = today.year; year > _century; year--) year,
  null,
  for (var year = _century; year >= _oldest; year--) year,
];

const _century = 2000;
const _oldest = 1917;

/// Asks for a birthday (CU §5.3): three wheels, so the year is as near as the
/// day. It answers null when it is closed.
Future<BirthdayChoice?> showBirthdaySheet(
  BuildContext context, {
  required Date? chosen,
  required Date today,
}) {
  final l10n = AppLocalizations.of(context);
  return showFoxSheet<BirthdayChoice>(
    context,
    title: l10n.customerProfileBirthday,
    closeLabel: l10n.countrySheetClose,
    fill: false,
    builder: (context) => _Wheels(chosen: chosen, today: today),
  );
}

class _Wheels extends StatefulWidget {
  const _Wheels({required this.chosen, required this.today});

  final Date? chosen;

  /// The day in Syria: a birthday is before it.
  final Date today;

  @override
  State<_Wheels> createState() => _WheelsState();
}

class _WheelsState extends State<_Wheels> {
  late final _years = birthdayYears(widget.today);
  late final _untitled = _years.indexOf(null);

  // Where each wheel stands. The first place of the days and the months, and
  // the null of the years, are their titles.
  late int _day = widget.chosen?.day ?? 0;
  late int _month = widget.chosen?.month ?? 0;
  late int _year = _years.contains(widget.chosen?.year)
      ? _years.indexOf(widget.chosen?.year)
      : _untitled;

  late final _dayWheel = FixedExtentScrollController(initialItem: _day);
  late final _monthWheel = FixedExtentScrollController(initialItem: _month);
  late final _yearWheel = FixedExtentScrollController(initialItem: _year);

  @override
  void dispose() {
    _dayWheel.dispose();
    _monthWheel.dispose();
    _yearWheel.dispose();
    super.dispose();
  }

  /// What still stands on its title: «اليوم والشهر».
  String _left(AppLocalizations l10n) =>
      [
        if (_day == 0) l10n.customerBirthdayDay,
        if (_month == 0) l10n.customerBirthdayMonth,
        if (_years[_year] == null) l10n.customerBirthdayYear,
      ].fold(
        '',
        (all, next) => all.isEmpty ? next : l10n.customerBirthdayAnd(all, next),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final left = _left(l10n);
    final year = _years[_year];
    final whole = left.isEmpty && year != null;
    final date = whole ? realDate(_day, _month, year) : null;
    final past = date != null && date.compareTo(widget.today) < 0;
    final month = _month == 0 ? '' : l10n.monthName('$_month');
    final line = switch (date) {
      _ when !whole => Text(
        l10n.customerBirthdayChoose(left),
        style: FoxType.body.copyWith(color: colors.text2),
      ),
      null => FoxNote(
        l10n.customerBirthdayNoSuchDay('$_day', month, '$year'),
        tone: FoxNoteTone.bad,
      ),
      _ when !past => FoxNote(
        l10n.customerProfileInvalidBirthday,
        tone: FoxNoteTone.bad,
      ),
      _ => Text(
        l10n.customerBirthdayChosen('$_day', month, '$year'),
        style: FoxType.strong.copyWith(color: colors.text),
      ),
    };
    final scaler = MediaQuery.textScalerOf(context);
    double high(TextStyle style) =>
        scaler.scale(style.fontSize! * style.height!);
    // A row to touch, and higher once the text is.
    final row = math.max(FoxSize.touch, high(FoxType.name) + FoxSpace.sm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.md,
      children: [
        // The wheels stay where they are while the line changes.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: high(FoxType.strong)),
          child: line,
        ),
        SizedBox(
          height: row * _Wheel.rows,
          child: Stack(
            children: [
              Center(
                child: Container(
                  height: row,
                  decoration: BoxDecoration(
                    color: colors.sunken,
                    borderRadius: BorderRadius.circular(FoxRadius.full),
                    border: Border.all(
                      color: colors.outline,
                      width: FoxStroke.thin,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: _Wheel(
                      name: l10n.customerBirthdayDay,
                      row: row,
                      controller: _dayWheel,
                      at: _day,
                      items: [
                        null,
                        for (var day = 1; day <= 31; day++)
                          (shown: '$day', spoken: '$day'),
                      ],
                      onTurned: (at) => setState(() => _day = at),
                    ),
                  ),
                  Expanded(
                    flex: 17,
                    child: _Wheel(
                      name: l10n.customerBirthdayMonth,
                      row: row,
                      controller: _monthWheel,
                      at: _month,
                      items: [
                        null,
                        for (var month = 1; month <= 12; month++)
                          (
                            shown: l10n.customerBirthdayMonthNumbered(
                              '$month',
                              l10n.monthName('$month'),
                            ),
                            spoken: l10n.monthName('$month'),
                          ),
                      ],
                      onTurned: (at) => setState(() => _month = at),
                    ),
                  ),
                  Expanded(
                    flex: 12,
                    child: _Wheel(
                      name: l10n.customerBirthdayYear,
                      row: row,
                      controller: _yearWheel,
                      at: _year,
                      items: [
                        for (final year in _years)
                          year == null
                              ? null
                              : (shown: '$year', spoken: '$year'),
                      ],
                      onTurned: (at) => setState(() => _year = at),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        FoxButton(
          label: l10n.customerDatePickerDone,
          onPressed: past
              ? () => Navigator.of(context).pop((date: date))
              : null,
        ),
        if (widget.chosen != null)
          Center(
            child: FoxButton(
              label: l10n.customerBirthdayRemove,
              kind: FoxButtonKind.quiet,
              wide: false,
              onPressed: () => Navigator.of(context).pop((date: null)),
            ),
          ),
      ],
    );
  }
}

/// One wheel: what stands in its middle is chosen. A drag turns it, a tap on a
/// line brings it to the middle, and a screen reader turns it by one.
class _Wheel extends StatelessWidget {
  const _Wheel({
    required this.name,
    required this.row,
    required this.controller,
    required this.at,
    required this.items,
    required this.onTurned,
  });

  /// The lines in sight.
  static const rows = 5;

  /// The lines fade towards both ends from here.
  static const _clear = [0.0, 0.38, 0.62, 1.0];

  /// Wide enough that the lines lie flat.
  static const _flat = 100.0;

  /// Its title too, for the one item that is null.
  final String name;
  final double row;
  final FixedExtentScrollController controller;
  final int at;
  final List<({String shown, String spoken})?> items;
  final ValueChanged<int> onTurned;

  void _turn(BuildContext context, int to) {
    if (to < 0 || to >= items.length) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpToItem(to);
      return;
    }
    unawaited(
      controller.animateToItem(
        to,
        duration: FoxMotion.swap,
        curve: FoxMotion.out,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final l10n = AppLocalizations.of(context);
    String spoken(int at) =>
        items[at]?.spoken ?? l10n.customerBirthdayChoose(name);
    final last = at == items.length - 1;
    final clear = colors.surface.withValues(alpha: 0);
    return Semantics(
      container: true,
      label: name,
      value: spoken(at),
      increasedValue: last ? null : spoken(at + 1),
      decreasedValue: at == 0 ? null : spoken(at - 1),
      onIncrease: last ? null : () => _turn(context, at + 1),
      onDecrease: at == 0 ? null : () => _turn(context, at - 1),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (tap) => _turn(
          context,
          at + ((tap.localPosition.dy - row * rows / 2) / row).round(),
        ),
        // The sheet's colour over the lines, without a layer of their own.
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.surface, clear, clear, colors.surface],
              stops: _clear,
            ),
          ),
          child: ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: row,
            diameterRatio: _flat,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onTurned,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: items.length,
              builder: (context, index) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    items[index]?.shown ?? name,
                    maxLines: 1,
                    style: index == at
                        ? FoxType.name.copyWith(color: colors.text)
                        : FoxType.body.copyWith(color: colors.text2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
