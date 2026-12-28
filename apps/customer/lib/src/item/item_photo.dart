import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/restaurant_card.dart';
import '../home/parts.dart';
import '../media_image.dart';

/// How wide the photo of an item is in the menu's rows.
const rowPhotoSide = 104.0;

/// How much of the photo the words of the item's page cover, with the round
/// corners of their ground.
const photoOverlap = FoxRadius.xl;

/// How high the photo stands over the item's page.
double itemPhotoHeight(BuildContext context) =>
    shortPhone(context) ? _shortHeight : _height;

const _height = 320.0;
const _shortHeight = 216.0;

/// The ground's colour behind the phone's own bar, whose icons no photo can be
/// trusted to show.
class PhotoShade extends StatelessWidget {
  const PhotoShade({super.key, this.shown = 1});

  /// How much of it is there, 0 to 1.
  final double shown;

  static const _dense = 0.75;

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).extension<FoxColors>()!.canvas;
    final bar = MediaQuery.paddingOf(context).top;
    final dense = canvas.withValues(alpha: _dense * shown);
    return IgnorePointer(
      child: SizedBox(
        width: double.infinity,
        height: bar + FoxSpace.lg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, bar / (bar + FoxSpace.lg), 1],
              colors: [dense, dense, canvas.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}

/// An item's photo at any size: the row's small picture, which the phone holds
/// already, until the large one is there. The words beside it name it.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.photoKey,
    required this.width,
    required this.height,
    this.grey = false,
  });

  final String photoKey;
  final double width;
  final double height;

  /// Without its colours: the item cannot be ordered.
  final bool grey;

  static const _mark = 52.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return ExcludeSemantics(
      child: Faded(
        closed: grey,
        whole: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: colors.sunken),
            MediaImage(
              imageKey: photoKey,
              width: width,
              height: height,
              asked: rowPhotoSide,
              label: '',
              missing: const Center(
                // smooth: the small mark, where no photo came.
                child: Opacity(opacity: 0.5, child: FoxMark(width: _mark)),
              ),
            ),
            MediaImage(
              imageKey: photoKey,
              width: width,
              height: height,
              asked: MediaQuery.sizeOf(context).width,
              label: '',
            ),
          ],
        ),
      ),
    );
  }
}
