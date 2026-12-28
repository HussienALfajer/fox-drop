import 'package:flutter/widgets.dart';

import '../drawn_at.dart';
import 'fox.dart';

/// The fox's face, in the bars that say how something goes.
enum FoxFace {
  smile,
  happy,
  wink,
  celebrate,
  cooking,
  asleep,
  sorry,
  delivering,
  riding,
}

/// The fox's head alone, still, [size] wide at the most.
class FoxHead extends StatelessWidget {
  const FoxHead(this.face, {super.key, required this.size});

  final FoxFace face;

  /// The largest it is shown at; it fills what it is given.
  final double size;

  /// The side the layers are laid out at.
  static const _side = 340.0;

  /// Written by `scripts/fox-layers.mjs`.
  static String fileOf(FoxFace face) => 'assets/fox/head-${face.name}.svg';

  @override
  Widget build(BuildContext context) => FittedBox(
    child: SizedBox.square(
      dimension: _side,
      child: DrawnAt(part: size / _side, child: FoxLayer(fileOf(face))),
    ),
  );
}
