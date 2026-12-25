import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runs [child] over a test's [container] and disposes it with the tree, as
/// the test ends, so no timer of a provider (a read again after a failed one)
/// is left for Flutter's check.
class TestScope extends StatefulWidget {
  const TestScope({super.key, required this.container, required this.child});

  final ProviderContainer container;
  final Widget child;

  @override
  State<TestScope> createState() => _TestScopeState();
}

class _TestScopeState extends State<TestScope> {
  @override
  void dispose() {
    widget.container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    container: widget.container,
    child: widget.child,
  );
}
