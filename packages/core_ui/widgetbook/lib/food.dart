import 'package:core_ui/core_ui.dart';
import 'package:customer/fox.dart';
import 'package:material_ui/material_ui.dart';

import 'fox.dart';

/// The foods of the categories, each on a tint of the brand: press one to see
/// its movement. The last has no drawing in the app, so its picture hops.
Widget foodPage(BuildContext context) => const _Foods();

class _Foods extends StatefulWidget {
  const _Foods();

  @override
  State<_Foods> createState() => _FoodsState();
}

class _FoodsState extends State<_Foods> {
  static const _names = [
    ('الكل', null),
    ('شاورما', 'shawarma'),
    ('برغر', 'burger'),
    ('مشاوي', 'kebab'),
    ('بيتزا', 'pizza'),
    ('فلافل', 'falafel'),
    ('حلويات', 'knafeh'),
    ('دجاج', 'chicken'),
    ('عصائر', 'juice'),
    ('بلا رسم', 'none'),
  ];
  final _plays = List.filled(_names.length, 0);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final tints = [
      colors.tintPeach,
      colors.tintSky,
      colors.tintEmber,
      colors.tintButter,
    ];
    return DefaultAssetBundle(
      bundle: customerAssets,
      child: Scaffold(
        backgroundColor: colors.canvas,
        body: Center(
          child: Wrap(
            spacing: FoxSpace.lg,
            runSpacing: FoxSpace.lg,
            children: [
              for (final (i, (name, code)) in _names.indexed)
                GestureDetector(
                  onTap: () => setState(() => _plays[i]++),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: FoxSpace.sm,
                    children: [
                      Container(
                        width: FoxSize.tileLg,
                        height: FoxSize.tileLg,
                        padding: const EdgeInsets.all(FoxSpace.sm),
                        decoration: BoxDecoration(
                          color: tints[i % tints.length],
                          borderRadius: BorderRadius.circular(FoxRadius.lg),
                        ),
                        child: code == null
                            ? FoodMix(plays: _plays[i])
                            : FoodArt(
                                code: code,
                                plays: _plays[i],
                                picture: const FoxIcon(FoxGlyph.bag),
                              ),
                      ),
                      Text(
                        name,
                        style: FoxType.label.copyWith(color: colors.text),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
