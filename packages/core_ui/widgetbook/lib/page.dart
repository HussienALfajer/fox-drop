import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A page of the workshop: a component's states, one under the other, as wide
/// as a phone, each under its name.
class StatesPage extends StatelessWidget {
  const StatesPage(this.states, {super.key});

  final List<(String, Widget)> states;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: ListView(
              padding: const EdgeInsets.all(FoxSpace.lg),
              children: [
                for (final (name, state) in states) ...[
                  Text(
                    name,
                    style: FoxType.caption.copyWith(color: colors.text2),
                  ),
                  const SizedBox(height: FoxSpace.xs),
                  state,
                  const SizedBox(height: FoxSpace.xl),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
