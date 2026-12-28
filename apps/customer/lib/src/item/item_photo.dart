import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../home/parts.dart';
import '../media_image.dart';

/// How wide the photo of an item is in the menu's rows.
const rowPhotoSide = 64.0;

/// How much of the photo the words of the item's page cover, with the round
/// corners of their ground.
const photoOverlap = FoxRadius.xl;

/// How high the photo stands over the item's page.
double itemPhotoHeight(BuildContext context) =>
    shortPhone(context) ? _shortHeight : _height;

const _height = 320.0;
const _shortHeight = 216.0;

/// An item's photo at any size: the row's small picture, which the phone holds
/// already, until the large one is there. The words beside it name it.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.photoKey,
    required this.width,
    required this.height,
  });

  final String photoKey;
  final double width;
  final double height;

  static const _mark = 52.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return ExcludeSemantics(
      child: ColoredBox(
        color: colors.sunken,
        child: Stack(
          fit: StackFit.expand,
          children: [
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
