import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth.dart';

// What the number's step and the code's step share.

/// The line under a field. Another text comes in from just below.
class SignInNote extends StatelessWidget {
  const SignInNote(this.text, {super.key, this.tone = FoxNoteTone.quiet});

  final String text;
  final FoxNoteTone tone;

  static const _whole = 1.0;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(text),
    tween: Tween(begin: 0, end: _whole),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.swap,
    curve: FoxMotion.out,
    // smooth: one short note.
    builder: (context, shown, child) => Opacity(
      opacity: shown,
      child: Transform.translate(
        offset: Offset(0, FoxSpace.sm * (1 - shown)),
        child: child,
      ),
    ),
    child: FoxNote(text, tone: tone),
  );
}

/// The support's phone and WhatsApp, once their numbers are read.
class SignInSupport extends ConsumerWidget {
  const SignInSupport({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final contact = ref.watch(customerAuth.contact).value;
    final launch = ref.read(customerAuth.launch);
    return Wrap(
      spacing: FoxSpace.sm,
      children: [
        if (contact?.phone case final phone?)
          FoxButton(
            label: l10n.customerCallSupport,
            kind: FoxButtonKind.quiet,
            wide: false,
            onPressed: () => unawaited(launch(Uri(scheme: 'tel', path: phone))),
          ),
        if (contact?.whatsapp case final whatsapp?)
          FoxButton(
            label: l10n.customerWhatsappSupport,
            kind: FoxButtonKind.quiet,
            wide: false,
            onPressed: () => unawaited(
              launch(Uri.https('wa.me', '/${whatsapp.substring(1)}')),
            ),
          ),
      ],
    );
  }
}

/// Shakes [child] once each time [times] grows: what it holds was refused.
class SignInShake extends StatefulWidget {
  const SignInShake({super.key, required this.times, required this.child});

  final int times;
  final Widget child;

  @override
  State<SignInShake> createState() => _SignInShakeState();
}

class _SignInShakeState extends State<SignInShake>
    with SingleTickerProviderStateMixin {
  static const _stops = [0.0, -9.0, 7.0, -4.0, 2.0, 0.0];

  late final _clock = AnimationController(
    vsync: this,
    duration: FoxMotion.swap,
  );
  late final _move = TweenSequence([
    for (var i = 1; i < _stops.length; i++)
      TweenSequenceItem(
        tween: Tween(begin: _stops[i - 1], end: _stops[i]),
        weight: 1,
      ),
  ]).animate(CurvedAnimation(parent: _clock, curve: Curves.easeOut));

  @override
  void didUpdateWidget(SignInShake old) {
    super.didUpdateWidget(old);
    if (widget.times > old.times && !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_clock.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _move,
    builder: (context, child) =>
        Transform.translate(offset: Offset(_move.value, 0), child: child),
    child: widget.child,
  );
}
