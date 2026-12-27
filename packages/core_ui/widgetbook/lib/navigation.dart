import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'page.dart';

/// The bottom bar over a page: press its places, also quickly.
Widget navBarPage(BuildContext context) => const StatesPage([
  ('اضغط على أماكنه', _Bar(ground: false)),
  ('فوق صفحة تُمرَّر', _Bar(ground: true)),
]);

class _Bar extends StatefulWidget {
  const _Bar({required this.ground});

  final bool ground;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  int _chosen = 0;

  @override
  Widget build(BuildContext context) => FoxNavBar(
    places: const [
      (glyph: FoxGlyph.home, label: 'الرئيسية'),
      (glyph: FoxGlyph.search, label: 'البحث'),
      (glyph: FoxGlyph.orders, label: 'طلباتي'),
      (glyph: FoxGlyph.user, label: 'حسابي'),
    ],
    chosen: _chosen,
    ground: widget.ground
        ? Theme.of(context).extension<FoxColors>()!.canvas
        : null,
    onChosen: (place) => setState(() => _chosen = place),
  );
}
