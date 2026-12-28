import 'package:flutter/widgets.dart';

/// The vector drawings under it are kept as pictures made for [part] of the size
/// they are laid out at, the size they are seen at: a larger one only takes
/// memory (docs/performance/customer-app.md, problem 9).
class DrawnAt extends StatelessWidget {
  const DrawnAt({super.key, required this.part, required this.child});

  final double part;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    // smooth: it builds again alone; what is under it is the same widget.
    data: MediaQuery.of(
      context,
    ).copyWith(devicePixelRatio: MediaQuery.devicePixelRatioOf(context) * part),
    child: child,
  );
}
