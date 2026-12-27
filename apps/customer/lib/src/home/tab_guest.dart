import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox.dart';
import '../fox/fox_scene.dart';
import '../router.dart';
import 'parts.dart';

/// A guest on a tab that needs an account (CU §5.1): the invitation, in the
/// tab's own place, and what a guest may open there.
class TabGuest extends StatelessWidget {
  const TabGuest({
    super.key,
    required this.path,
    required this.title,
    this.lines = const [],
  });

  /// The tab, to come back to after the sign-in.
  final String path;
  final String title;

  /// What is open to a guest too, as (its name, where it leads).
  final List<(String, String)> lines;

  static const _fox = 210.0;
  static const _shortFox = 150.0;

  /// Its sides are a little wider than the other screens'.
  static const _sides = FoxSpace.sm + FoxSpace.lg;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: colors.canvas,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          _sides,
          padding.top + FoxSpace.xl,
          _sides,
          padding.bottom + FoxSpace.lg,
        ),
        children: [
          Center(
            child: SizedBox.square(
              dimension: shortPhone(context) ? _shortFox : _fox,
              child: const Fox(scene: FoxScene.signIn),
            ),
          ),
          const SizedBox(height: FoxSpace.lg),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: FoxType.heading.copyWith(color: colors.text),
            ),
          ),
          const SizedBox(height: FoxSpace.lg),
          FoxButton(
            key: const Key('tab-sign-in'),
            label: AppLocalizations.of(context).signInTitle,
            onPressed: () => unawaited(context.push<void>(signInFrom(path))),
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: FoxSpace.lg),
            DecoratedBox(
              decoration: BoxDecoration(border: _edge(colors)),
              child: Column(
                children: [
                  for (final (name, to) in lines)
                    _Line(name: name, edge: _edge(colors, under: true), to: to),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Border _edge(FoxColors colors, {bool under = false}) {
    final side = BorderSide(color: colors.divider, width: FoxStroke.thin);
    return under ? Border(bottom: side) : Border(top: side);
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.name, required this.edge, required this.to});

  final String name;
  final Border edge;
  final String to;

  static const _height = 56.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: name,
      radius: FoxRadius.sm,
      onPressed: () => unawaited(context.push<void>(to)),
      child: Container(
        constraints: const BoxConstraints(minHeight: _height),
        decoration: BoxDecoration(border: edge),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: FoxType.body.copyWith(color: colors.text),
              ),
            ),
            FoxIcon(
              FoxGlyph.chevronLeft,
              size: FoxSize.iconSm,
              color: colors.text,
            ),
          ],
        ),
      ),
    );
  }
}
