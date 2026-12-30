import 'package:flutter/widgets.dart';

/// Tells [onBack] when what was over [child] has gone. Only this builds then,
/// not [child]: every card of the home is in one, and all of them built in the
/// frame in which a page came or went (docs/performance/customer-app.md,
/// problem 1).
class BackInFront extends StatefulWidget {
  const BackInFront({super.key, required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  State<BackInFront> createState() => _BackInFrontState();
}

class _BackInFrontState extends State<BackInFront> {
  bool _seen = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final seen = TickerMode.valuesOf(context).enabled;
    if (seen && !_seen) widget.onBack();
    _seen = seen;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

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
