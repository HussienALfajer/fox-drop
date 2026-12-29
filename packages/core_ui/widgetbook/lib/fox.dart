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

final AssetBundle customerAssets = _CustomerAssets();

/// Every scene at rest, with some digits typed.
Widget foxScenesPage(BuildContext context) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return DefaultAssetBundle(
    bundle: customerAssets,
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
                  textAlign: TextAlign.center,
                  style: FoxType.caption.copyWith(color: colors.text),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Every face of his head.
Widget foxHeadsPage(BuildContext context) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return DefaultAssetBundle(
    bundle: customerAssets,
    child: Scaffold(
      backgroundColor: colors.surface,
      body: GridView.extent(
        maxCrossAxisExtent: 120,
        padding: const EdgeInsets.all(FoxSpace.lg),
        children: [
          for (final face in FoxFace.values)
            Column(
              children: [
                SizedBox.square(
                  dimension: FoxSize.touch,
                  child: FoxHead(face, size: FoxSize.touch),
                ),
                Text(
                  face.name,
                  style: FoxType.caption.copyWith(color: colors.text),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// The running order, each stage at work, with its head for the thin bar.
Widget orderFoxPage(BuildContext context) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return DefaultAssetBundle(
    bundle: customerAssets,
    child: Scaffold(
      backgroundColor: colors.tintPeach,
      body: GridView.extent(
        maxCrossAxisExtent: 260,
        padding: const EdgeInsets.all(FoxSpace.lg),
        childAspectRatio: 0.8,
        children: [
          for (final stage in OrderStage.values)
            Column(
              children: [
                Expanded(child: OrderFox(stage)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: FoxSpace.sm,
                  children: [
                    SizedBox.square(
                      dimension: FoxSize.chip,
                      child: OrderHead(stage),
                    ),
                    Text(
                      stage.name,
                      style: FoxType.caption.copyWith(color: colors.text),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// The running order as the home shows it: small, and passing from a stage to
/// the next.
Widget orderTryPage(BuildContext context) => const _OrderTry();

class _OrderTry extends StatefulWidget {
  const _OrderTry();

  @override
  State<_OrderTry> createState() => _OrderTryState();
}

class _OrderTryState extends State<_OrderTry> {
  OrderStage _stage = OrderStage.waiting;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return DefaultAssetBundle(
      bundle: customerAssets,
      child: Scaffold(
        backgroundColor: colors.canvas,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: FoxSpace.lg,
            children: [
              ClipRect(
                child: ColoredBox(
                  color: colors.tintPeach,
                  child: SizedBox(
                    width: 358,
                    height: 136,
                    child: OrderFox(_stage),
                  ),
                ),
              ),
              FoxButton(
                label: 'المرحلة التالية',
                wide: false,
                onPressed: () => setState(() {
                  const stages = OrderStage.values;
                  _stage = stages[(_stage.index + 1) % stages.length];
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
      bundle: customerAssets,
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
