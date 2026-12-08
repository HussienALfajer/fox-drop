import 'dart:convert';
import 'dart:io';

import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// Every coded component's variant properties, as its Dart enums give them.
// `State` is not a parameter (disabled is a null onPressed, loading a flag,
// pressed and focused come from a WidgetStatesController).
final _enums = <String, Map<String, List<Enum>>>{
  'FoxButton': {'Tone': FoxButtonTone.values, 'Size': FoxButtonSize.values},
  'FoxPriceButton': {'Tone': FoxPriceButtonTone.values},
  'FoxIconButton': {
    'Tone': FoxIconButtonTone.values,
    'Size': FoxIconButtonSize.values,
  },
  'FoxLink': {'Kind': FoxLinkKind.values},
};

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

  for (final entry in coded) {
    final name = entry['name'] as String;
    test('$name matches its Dart class and enums', () {
      final code = entry['code'] as Map<String, dynamic>;
      expect(code['name'], _className(name));
      expect(
        File('${root.path}/${code['path']}').existsSync(),
        isTrue,
        reason: '${code['path']} does not exist',
      );
      final enums = _enums[code['name']];
      expect(enums, isNotNull, reason: 'add ${code['name']} to _enums');
      final variants = {
        for (final MapEntry(:key, :value)
            in (entry['properties'] as Map<String, dynamic>).entries)
          if (value is List && key != 'State') key: value.cast<String>(),
      };
      expect(enums!.keys, unorderedEquals(variants.keys));
      for (final MapEntry(:key, :value) in variants.entries) {
        expect(
          enums[key]!.map((option) => option.name).toList(),
          value.map(_camel).toList(),
          reason: '$name $key',
        );
      }
    });
  }
}
