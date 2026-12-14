import 'dart:convert';
import 'dart:io';

import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// Every coded component's variant properties, as its Dart enums give them.
// `State` is not a parameter (disabled is a null callback, loading a flag,
// pressed and focused come from a WidgetStatesController, selected, filled,
// error, min and max from the data) unless the class gives it an enum: then
// it is the component's content and is checked like the others.
final _enums = <String, Map<String, List<Enum>>>{
  'FoxButton': {'Tone': FoxButtonTone.values, 'Size': FoxButtonSize.values},
  'FoxPriceButton': {'Tone': FoxPriceButtonTone.values},
  'FoxIconButton': {
    'Tone': FoxIconButtonTone.values,
    'Size': FoxIconButtonSize.values,
  },
  'FoxLink': {'Kind': FoxLinkKind.values},
  'FoxDivider': {'Kind': FoxDividerKind.values},
  'FoxThumb': {'Size': FoxThumbSize.values},
  'FoxAvatar': {'Size': FoxAvatarSize.values},
  'FoxCountBadge': {
    'Tone': FoxCountBadgeTone.values,
    'Size': FoxCountBadgeSize.values,
  },
  'FoxStepBadge': {
    'Size': FoxStepBadgeSize.values,
    'State': FoxStepBadgeState.values,
  },
  'FoxStatusBadge': {
    'Emphasis': FoxStatusBadgeEmphasis.values,
    'Tone': FoxStatusBadgeTone.values,
  },
  'FoxTag': {'Tone': FoxTagTone.values},
  'FoxStatusStrip': {
    'Tone': FoxStatusStripTone.values,
    'Placement': FoxStatusStripPlacement.values,
  },
  'FoxCard': {'Size': FoxCardSize.values, 'Tone': FoxCardTone.values},
  'FoxNumberCard': {
    'Size': FoxNumberCardSize.values,
    'Tone': FoxNumberCardTone.values,
  },
  'FoxChip': {'Size': FoxChipSize.values},
  'FoxOptionChip': {},
  'FoxQuantityStepper': {'Size': FoxQuantityStepperSize.values},
  'FoxSearchField': {},
  'FoxTextField': {'Lines': FoxTextFieldLines.values},
  'FoxAmountField': {},
};

// A two-option property whose first option is `default`, a reserved word in
// Dart: the class gives it a boolean named after the other option.
const _flags = <String, Map<String, String>>{
  'FoxAvatar': {'Ring': 'active'},
};

// A property whose options are `false` and `true` is a boolean parameter of
// the class, named after the property: `Selected` is `selected`.
bool _isBoolean(Object? value) =>
    value is List &&
    value.length == 2 &&
    value[0] == 'false' &&
    value[1] == 'true';

// `danger-solid` → `dangerSolid`.
String _camel(String option) => option.replaceAllMapped(
  RegExp('-([a-z0-9])'),
  (match) => match[1]!.toUpperCase(),
);

// `Price button` → `FoxPriceButton`.
String _className(String name) =>
    'Fox${name.split(' ').map((word) => word[0].toUpperCase() + word.substring(1)).join()}';

void main() {
  // flutter test runs in the package's folder.
  final root = Directory.current.parent.parent;
  final registry =
      jsonDecode(
            File('${root.path}/docs/design/registry.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  // The icons are coded by FoxIcon and have no variants: the Node test
  // scripts/figma/registry.test.mjs matches them with icons.json.
  final coded = [
    for (final entry in registry['components'] as List<dynamic>)
      if ((entry as Map<String, dynamic>)['status'] == 'coded' &&
          !(entry['name'] as String).startsWith('Icon/'))
        entry,
  ];

  test('the button family is coded', () {
    expect(
      coded.map((entry) => entry['name']),
      containsAll(['Button', 'Price button', 'Icon button', 'Link']),
    );
  });

  test('the rest of wave 1 is coded', () {
    expect(
      coded.map((entry) => entry['name']),
      containsAll([
        'Divider',
        'Thumb',
        'Avatar',
        'Count badge',
        'Step badge',
        'Status badge',
        'Tag',
        'Status strip',
        'Card',
        'Number card',
        'Chip',
        'Option chip',
        'Quantity stepper',
        'Search field',
        'Text field',
        'Amount field',
      ]),
    );
  });

  // The classes that several sets share: `Outline button` is drawn apart in
  // Figma and coded as `FoxButton` with its outline tones. Such a set lists
  // some of the class's options, in the class's order.
  final classes = [
    for (final entry in coded)
      (entry['code'] as Map<String, dynamic>)['name'] as String,
  ];
  final shared = {
    for (final name in classes)
      if (classes.where((other) => other == name).length > 1) name,
  };

  for (final entry in coded) {
    final name = entry['name'] as String;
    test('$name matches its Dart class and enums', () {
      final code = entry['code'] as Map<String, dynamic>;
      if (shared.contains(code['name'])) {
        expect(
          coded.map((other) => _className(other['name'] as String)),
          contains(code['name']),
          reason: 'a shared class is named after one of its sets',
        );
      } else {
        expect(code['name'], _className(name));
      }
      expect(
        File('${root.path}/${code['path']}').existsSync(),
        isTrue,
        reason: '${code['path']} does not exist',
      );
      final enums = _enums[code['name']];
      expect(enums, isNotNull, reason: 'add ${code['name']} to _enums');
      final flags = _flags[code['name']] ?? const {};
      final variants = {
        for (final MapEntry(:key, :value)
            in (entry['properties'] as Map<String, dynamic>).entries)
          if (value is List &&
              !_isBoolean(value) &&
              (key != 'State' || enums!.containsKey('State')) &&
              !flags.containsKey(key))
            key: value.cast<String>(),
      };
      final source = File('${root.path}/${code['path']}').readAsStringSync();
      for (final MapEntry(:key, :value)
          in (entry['properties'] as Map<String, dynamic>).entries) {
        if (!_isBoolean(value)) continue;
        final field = key[0].toLowerCase() + key.substring(1);
        expect(
          source,
          contains('final bool $field;'),
          reason: '$name $key is the boolean $field',
        );
      }
      for (final MapEntry(:key, :value) in flags.entries) {
        expect((entry['properties'] as Map<String, dynamic>)[key], [
          'default',
          value,
        ], reason: '$name $key is the flag $value');
      }
      expect(enums!.keys, unorderedEquals(variants.keys));
      for (final MapEntry(:key, :value) in variants.entries) {
        final options = enums[key]!.map((option) => option.name).toList();
        final drawn = value.map(_camel).toList();
        expect(
          shared.contains(code['name'])
              ? options.where(drawn.contains).toList()
              : options,
          drawn,
          reason: '$name $key',
        );
      }
    });
  }
}
