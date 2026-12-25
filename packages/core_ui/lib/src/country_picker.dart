import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// A country of the phone field: its ISO code, its calling code without the
/// plus, and its Arabic and English names.
typedef FoxCountry = ({String iso, String code, String ar, String en});

/// The countries to choose from: the pinned ones, the last one used, then all
/// the others in the order given; found by either name or by the calling code.
class FoxCountryPicker extends StatefulWidget {
  const FoxCountryPicker({
    super.key,
    required this.countries,
    required this.pinned,
    required this.selected,
    required this.searchHint,
    required this.pinnedTitle,
    required this.allTitle,
    required this.emptyText,
    required this.onPicked,
    this.last,
  });

  final List<FoxCountry> countries;

  /// The ISO codes that come first, in this order.
  final List<String> pinned;

  /// The ISO code of the last one used.
  final String? last;

  /// The ISO code of the one picked now.
  final String selected;
  final String searchHint;
  final String pinnedTitle;
  final String allTitle;
  final String emptyText;
  final ValueChanged<FoxCountry> onPicked;

  @override
  State<FoxCountryPicker> createState() => _FoxCountryPickerState();
}

class _FoxCountryPickerState extends State<FoxCountryPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final byIso = {for (final each in widget.countries) each.iso: each};
    final first = [
      for (final iso in {...widget.pinned, ?widget.last}) ?byIso[iso],
    ];
    final rest = [
      for (final each in widget.countries)
        if (!first.contains(each)) each,
    ];
    final query = _Query(_query);
    final rows = <Widget>[
      if (query.isEmpty) ...[
        _Title(widget.pinnedTitle),
        ...first.map(_row),
        _Title(widget.allTitle),
        ...rest.map(_row),
      ] else
        ...[...first, ...rest].where(query.finds).map(_row),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: FoxSpace.sm,
      children: [
        _Search(
          hint: widget.searchHint,
          isCode: query.isCode,
          onChanged: (text) => setState(() => _query = text),
        ),
        Expanded(
          child: rows.isEmpty
              ? _Empty(widget.emptyText)
              : ListView.builder(
                  // Clear of the system's own bar under the last country.
                  padding: EdgeInsets.only(
                    bottom:
                        FoxSpace.xxl + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: rows.length,
                  itemBuilder: (context, index) => rows[index],
                ),
        ),
      ],
    );
  }

  Widget _row(FoxCountry country) => _Row(
    country,
    selected: country.iso == widget.selected,
    onPressed: () => widget.onPicked(country),
  );
}

class _Search extends StatelessWidget {
  const _Search({
    required this.hint,
    required this.isCode,
    required this.onChanged,
  });

  final String hint;

  /// A calling code reads left to right, with its plus before it.
  final bool isCode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(FoxRadius.full),
      borderSide: BorderSide(color: color, width: width),
    );
    final field = TextField(
      onChanged: onChanged,
      textDirection: isCode ? TextDirection.ltr : null,
      textAlign: isCode ? TextAlign.end : TextAlign.start,
      autocorrect: false,
      textInputAction: TextInputAction.search,
      cursorColor: colors.pick,
      style: FoxType.body.copyWith(color: colors.text),
      decoration: InputDecoration(
        hint: ExcludeSemantics(
          child: Text(hint, style: FoxType.body.copyWith(color: colors.text2)),
        ),
        filled: true,
        fillColor: colors.sunken,
        hoverColor: colors.sunken,
        constraints: const BoxConstraints(minHeight: FoxSize.touch),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.xl,
          vertical: FoxSpace.md,
        ),
        enabledBorder: edge(colors.outline, FoxStroke.thin),
        // Material's own edge would be the orange (this package's CLAUDE.md).
        focusedBorder: edge(colors.pick, FoxStroke.thick),
      ),
    );
    // Its name for a screen reader, which the hint gives only while it is empty.
    return MergeSemantics(
      child: Semantics(label: hint, child: field),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      FoxSpace.sm,
      FoxSpace.md,
      FoxSpace.sm,
      FoxSpace.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: FoxType.label.copyWith(
          color: Theme.of(context).extension<FoxColors>()!.text2,
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.country, {required this.selected, required this.onPressed});

  final FoxCountry country;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final ink = selected ? colors.ok : colors.text;
    return FoxPress(
      label: '${country.ar}، +${country.code}',
      selected: selected,
      radius: FoxRadius.sm,
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: FoxSize.touch),
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.sm,
          vertical: FoxSpace.md,
        ),
        decoration: BoxDecoration(
          border: BorderDirectional(
            bottom: BorderSide(color: colors.divider, width: FoxStroke.thin),
          ),
        ),
        child: Row(
          spacing: FoxSpace.sm,
          children: [
            Expanded(
              child: Text(
                country.ar,
                style: FoxType.strong.copyWith(color: ink),
              ),
            ),
            if (selected)
              FoxIcon(FoxGlyph.check, size: FoxSize.iconSm, color: ink),
            Text(
              '+${country.code}',
              textDirection: TextDirection.ltr,
              style: FoxType.strong.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: FoxSpace.sm,
      vertical: FoxSpace.lg,
    ),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: FoxType.body.copyWith(
          color: Theme.of(context).extension<FoxColors>()!.text2,
        ),
      ),
    ),
  );
}

/// What was searched for, read as a name or as a calling code.
class _Query {
  _Query(String text)
    : _name = _plain(text),
      _code = _plain(text).replaceFirst(RegExp(r'^(\+|00)'), '');

  final String _name;
  final String _code;

  /// The beginning of a code (`+`, `0`, `00`) asks for nothing yet.
  bool get isEmpty => const {'', '+', '0', '00'}.contains(_name);
  bool get isCode => _name.startsWith(RegExp('[+0-9]'));

  bool finds(FoxCountry country) =>
      _plain(country.ar).contains(_name) ||
      _plain(country.en).contains(_name) ||
      (_code.isNotEmpty && country.code.startsWith(_code));

  /// The letters people write in more than one way made one: the hamza, the
  /// taa marbuta, the final yaa, the marks over a letter, and the digits.
  static String _plain(String text) {
    final out = StringBuffer();
    for (final rune in text.trim().toLowerCase().runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        out.write(rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        out.write(rune - 0x06F0);
      } else if (rune < 0x064B || rune > 0x0652) {
        final letter = String.fromCharCode(rune);
        out.write(_same[letter] ?? letter);
      }
    }
    return out.toString();
  }

  static const _same = {
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ة': 'ه',
    'ى': 'ي',
    'ؤ': 'و',
    'ئ': 'ي',
    'å': 'a',
    'ã': 'a',
    'ç': 'c',
    'é': 'e',
    'í': 'i',
    'ô': 'o',
    'ü': 'u',
  };
}
