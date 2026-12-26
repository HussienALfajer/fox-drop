import 'package:core_ui/core_ui.dart';
import 'package:customer/fox.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The customer app's drawings, which its own code asks for as its own.
class _CustomerAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      rootBundle.load('packages/customer/$key');
}

final _assets = _CustomerAssets();

/// Every scene at rest, with some digits typed.
Widget foxScenesPage(BuildContext context) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return DefaultAssetBundle(
    bundle: _assets,
    child: Scaffold(
      backgroundColor: colors.tintSky,
      body: GridView.extent(
        maxCrossAxisExtent: 200,
        padding: const EdgeInsets.all(FoxSpace.lg),
        childAspectRatio: 0.8,
        children: [
          for (final scene in FoxScene.values)
            Column(
              children: [
                Expanded(
                  child: Fox(
                    scene: scene,
                    typed: switch (scene) {
                      FoxScene.numberAsk || FoxScene.numberShort => '944123',
                      FoxScene.codeSent => '482',
                      _ => '',
                    },
                    of: scene == FoxScene.codeSent ? 6 : 9,
                    board: FoxBoard(
                      ask: 'اسمك؟',
                      first: scene == FoxScene.detailsMissing ? 'ليان' : '',
                      last: 'الحلبي',
                      failed: scene == FoxScene.detailsMissing,
                    ),
                  ),
                ),
                Text(
                  scene.name,
                  style: FoxType.caption.copyWith(color: colors.text),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// The fox as he lives on a screen: change his scene, type, and repeat a
/// mistake.
Widget foxTryPage(BuildContext context) => const _Try();

class _Try extends StatefulWidget {
  const _Try();

  @override
  State<_Try> createState() => _TryState();
}

class _TryState extends State<_Try> {
  FoxScene _scene = FoxScene.numberAsk;
  String _typed = '';
  int _refusals = 0;

  /// Names of every length, for his board; the first asks for one.
  static const _names = [
    ('', ''),
    ('لي', ''),
    ('ليان', 'الحلبي'),
    ('Çiğdem', 'Öztürk'),
    ('عبد الرحمن عبد الرحيم الحلبي', 'آل عبد الكريم العبد الله'),
  ];
  int _name = 0;
  bool _failed = false;

  int get _of => _scene == FoxScene.codeSent ? 6 : 9;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return DefaultAssetBundle(
      bundle: _assets,
      child: Scaffold(
        backgroundColor: colors.tintSky,
        body: Column(
          children: [
            Expanded(
              child: ClipRect(
                child: Padding(
                  padding: const EdgeInsets.only(top: FoxSpace.xxl),
                  child: Fox(
                    scene: _scene,
                    typed: _typed,
                    of: _of,
                    refusals: _refusals,
                    board: FoxBoard(
                      ask: 'اسمك؟',
                      first: _names[_name].$1,
                      last: _names[_name].$2,
                      failed: _failed,
                    ),
                  ),
                ),
              ),
            ),
            Material(
              color: colors.surface,
              child: Padding(
                padding: const EdgeInsets.all(FoxSpace.lg),
                child: Wrap(
                  spacing: FoxSpace.sm,
                  runSpacing: FoxSpace.sm,
                  children: [
                    for (final scene in FoxScene.values)
                      FoxButton(
                        label: scene.name,
                        kind: scene == _scene
                            ? FoxButtonKind.second
                            : FoxButtonKind.quiet,
                        wide: false,
                        onPressed: () => setState(() {
                          _scene = scene;
                          _typed = '';
                        }),
                      ),
                    FoxButton(
                      label: 'اكتب رقماً',
                      wide: false,
                      onPressed: _typed.length < _of
                          ? () => setState(
                              () => _typed += '${(_typed.length + 1) % 10}',
                            )
                          : null,
                    ),
                    FoxButton(
                      label: 'اسم آخر على اللوحة',
                      wide: false,
                      onPressed: () =>
                          setState(() => _name = (_name + 1) % _names.length),
                    ),
                    FoxButton(
                      label: 'شارة العطل',
                      wide: false,
                      onPressed: () => setState(() => _failed = !_failed),
                    ),
                    FoxButton(
                      label: 'كرّر الخطأ',
                      wide: false,
                      onPressed: () => setState(() => _refusals++),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
