import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The sides of [FoxThumb]: 48, 64, 96 and 108.
enum FoxThumbSize { sm, md, lg, xl }

/// The registry's «Thumb»: the small picture of a thing (a dish, a
/// restaurant) in the cards' shape with no ember (06-components.md,
/// "Basics"). Without an [image] it shows the bag icon on the track. The
/// photo's loading and failed states come with the first flow that loads one.
class FoxThumb extends StatelessWidget {
  const FoxThumb({super.key, this.size = FoxThumbSize.sm, this.image});

  final FoxThumbSize size;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (side, iconSize) = switch (size) {
      FoxThumbSize.sm => (FoxSize.size48, FoxSize.size20),
      FoxThumbSize.md => (FoxSize.size64, FoxSize.size24),
      FoxThumbSize.lg => (FoxSize.size96, FoxSize.size24),
      FoxThumbSize.xl => (FoxSize.size108, FoxSize.size24),
    };
    return SizedBox.square(
      dimension: side,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bgTrack,
          borderRadius: foxBoxRadiusDirectional(FoxRadius.radiusSm),
          image: switch (image) {
            final image? => DecorationImage(image: image, fit: BoxFit.cover),
            null => null,
          },
        ),
        child: image == null
            ? Center(child: FoxIcon(FoxIcons.bag, size: iconSize))
            : null,
      ),
    );
  }
}
