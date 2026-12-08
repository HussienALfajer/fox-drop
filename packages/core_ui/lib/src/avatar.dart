import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';

/// The sides of [FoxAvatar]: 32, 40 and 56.
enum FoxAvatarSize { sm, md, lg }

/// The registry's «Avatar»: a person (a captain, a customer, a cashier) as a
/// circle with the first letter of the name (06-components.md, "Basics").
/// [active] is the registry's `Ring=active`: a 2 px accent ring for the one
/// active now.
class FoxAvatar extends StatelessWidget {
  const FoxAvatar({
    super.key,
    required this.initial,
    this.size = FoxAvatarSize.sm,
    this.active = false,
  });

  final String initial;
  final FoxAvatarSize size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (side, style) = switch (size) {
      FoxAvatarSize.sm => (FoxSize.size32, FoxTextStyles.headingXs),
      FoxAvatarSize.md => (FoxSize.size40, FoxTextStyles.headingSm),
      FoxAvatarSize.lg => (FoxSize.size56, FoxTextStyles.headingLg),
    };
    return SizedBox.square(
      dimension: side,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bgSurface,
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? colors.borderAccent : colors.borderDefault,
            width: active ? FoxStroke.strokeThick : FoxStroke.strokeThin,
          ),
        ),
        child: Center(
          child: Text(
            initial,
            maxLines: 1,
            style: style.copyWith(color: colors.textPrimary),
          ),
        ),
      ),
    );
  }
}
