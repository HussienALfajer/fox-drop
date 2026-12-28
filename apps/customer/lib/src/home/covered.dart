import 'package:flutter/widgets.dart';

/// Keeps the phone's measures of when [child] was last in front while another
/// page or tab covers it, so the keyboard of that one does not build it anew in
/// every frame (docs/performance/customer-app.md, problem 2).
class Covered extends StatefulWidget {
  const Covered({super.key, required this.child});

  final Widget child;

  @override
  State<Covered> createState() => _CoveredState();
}

class _CoveredState extends State<Covered> {
  MediaQueryData? _last;

  @override
  Widget build(BuildContext context) {
    // smooth: only this builds again, and passes on what it kept.
    final now = MediaQuery.of(context);
    // Off under an opaque page, and on again as that page begins to leave.
    if (TickerMode.valuesOf(context).enabled) _last = now;
    return MediaQuery(data: _last ?? now, child: widget.child);
  }
}
