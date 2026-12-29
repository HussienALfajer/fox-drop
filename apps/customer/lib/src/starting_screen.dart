import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// While the stored session is read, before the first real screen: the ground
/// of the launch screen, under the opening scene (`opening_ride/`).
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: Theme.of(context).extension<FoxColors>()!.action);
  }
}
