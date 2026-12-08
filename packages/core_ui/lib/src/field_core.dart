import 'package:core_theme/core_theme.dart';
import 'package:flutter/cupertino.dart'
    show cupertinoTextSelectionHandleControls;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fox_box_shape.dart';

/// What a field's frame needs to know to draw itself.
class FoxFieldState {
  const FoxFieldState({
    required this.focused,
    required this.enabled,
    required this.hasText,
  });

  final bool focused;
  final bool enabled;
  final bool hasText;
}

/// The typing part shared by the three fields (docs/design/06-components.md,
/// "Fields"), built on [EditableText] so every colour, size and style comes
/// from `core_theme`: the placeholder in `text/secondary`, the typed text in
/// [style], the orange caret. It owns the controller and the focus node when
/// the caller gives none, and tells [builder] whether the field is focused
/// (or forced so by [statesController]), enabled and filled.
class FoxFieldCore extends StatefulWidget {
  const FoxFieldCore({
    super.key,
    required this.style,
    required this.placeholderStyle,
    required this.cursorWidth,
    required this.cursorHeight,
    required this.builder,
    this.controller,
    this.focusNode,
    this.statesController,
    this.enabled = true,
    this.placeholder,
    this.minLines,
    this.maxLines = 1,
    this.forceLine = true,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final TextStyle style;
  final TextStyle placeholderStyle;
  final double cursorWidth;
  final double cursorHeight;
  final Widget Function(
    BuildContext context,
    FoxFieldState state,
    Widget editable,
    TextEditingController controller,
  )
  builder;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final WidgetStatesController? statesController;
  final bool enabled;
  final String? placeholder;
  final int? minLines;
  final int? maxLines;

  /// False makes the text as wide as it is, not as its space: the amount.
  final bool forceLine;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<FoxFieldCore> createState() => _FoxFieldCoreState();
}

class _FoxFieldCoreState extends State<FoxFieldCore>
    implements TextSelectionGestureDetectorBuilderDelegate {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocus;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  // The selection gestures of a text field (tap to place the caret, long
  // press and double tap to select, the copy and paste menu), as Material's
  // TextField has them.
  late final _gestures = TextSelectionGestureDetectorBuilder(delegate: this);

  @override
  final GlobalKey<EditableTextState> editableTextKey =
      GlobalKey<EditableTextState>();

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => widget.enabled;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
    widget.statesController?.addListener(_changed);
  }

  @override
  void didUpdateWidget(FoxFieldCore old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownedController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownedFocus)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
    if (old.statesController != widget.statesController) {
      old.statesController?.removeListener(_changed);
      widget.statesController?.addListener(_changed);
    }
    if (!widget.enabled && _focus.hasFocus) _focus.unfocus();
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    widget.statesController?.removeListener(_changed);
    _ownedController?.dispose();
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final state = FoxFieldState(
      focused:
          widget.enabled &&
          (_focus.hasFocus ||
              (widget.statesController?.value.contains(WidgetState.focused) ??
                  false)),
      enabled: widget.enabled,
      hasText: _controller.text.isNotEmpty,
    );
    final platform = Theme.of(context).platform;
    final cupertino =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    final editable = EditableText(
      key: editableTextKey,
      controller: _controller,
      focusNode: _focus,
      readOnly: !widget.enabled,
      style: widget.style,
      cursorColor: colors.bgBrand,
      backgroundCursorColor: colors.textSecondary,
      cursorWidth: widget.cursorWidth,
      cursorHeight: widget.cursorHeight,
      cursorRadius: const Radius.circular(FoxStroke.strokeThin),
      selectionColor: colors.bgTrack,
      selectionControls: widget.enabled
          ? (cupertino
                ? cupertinoTextSelectionHandleControls
                : materialTextSelectionHandleControls)
          : null,
      contextMenuBuilder: (context, state) =>
          AdaptiveTextSelectionToolbar.editableText(editableTextState: state),
      rendererIgnoresPointer: true,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      forceLine: widget.forceLine,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      textInputAction: widget.textInputAction,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
    final typing = Stack(
      // Several lines start at the top, as the typed text does.
      alignment: widget.maxLines == 1
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.topStart,
      children: [
        if (!state.hasText && widget.placeholder != null)
          Text(
            widget.placeholder!,
            maxLines: widget.maxLines,
            overflow: TextOverflow.ellipsis,
            style: widget.placeholderStyle,
          ),
        // A disabled field takes no focus, so no input.
        ExcludeFocus(
          excluding: !widget.enabled,
          child: _gestures.buildGestureDetector(
            behavior: HitTestBehavior.translucent,
            child: editable,
          ),
        ),
      ],
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.enabled ? _focus.requestFocus : null,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.text
            : SystemMouseCursors.basic,
        // The selection handles in the brand colour.
        child: TextSelectionTheme(
          data: TextSelectionThemeData(selectionHandleColor: colors.bgBrand),
          child: widget.builder(context, state, typing, _controller),
        ),
      ),
    );
  }
}

/// The frame shared by the fields: `bg/surface` and a thin `border/default`
/// outline; focused a 2 px `border/selected` outline; error a 2 px
/// `border/danger` outline; disabled the buttons' look. The outlines are
/// drawn inside, so the size never changes. The square bottom end corner in
/// every state.
FoxBoxPainter foxFieldPainter(
  BuildContext context,
  FoxFieldState state, {
  bool error = false,
}) {
  final colors = foxColorsOf(context);
  final radius = foxBoxRadius(FoxRadius.radiusSm, Directionality.of(context));
  final (fill, outline, width) = !state.enabled
      ? (colors.bgTrack, null, FoxStroke.strokeThin)
      : error
      ? (colors.bgSurface, colors.borderDanger, FoxStroke.strokeThick)
      : state.focused
      ? (colors.bgSurface, colors.borderSelected, FoxStroke.strokeThick)
      : (colors.bgSurface, colors.borderDefault, FoxStroke.strokeThin);
  return FoxBoxPainter(
    borderRadius: radius,
    ringRadius: radius,
    fill: fill,
    outline: outline,
    outlineWidth: width,
  );
}
