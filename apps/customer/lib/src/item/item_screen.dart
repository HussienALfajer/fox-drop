import 'dart:async';
import 'dart:math' as math;

import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../cart/cart.dart';
import '../cart/cart_tells.dart';
import '../cart/item_choice.dart';
import '../cart/new_cart_question.dart';
import '../checkout/quote.dart';
import '../device.dart';
import '../emergency_stop.dart';
import '../fox/fox_scene.dart';
import '../home/parts.dart';
import '../home/spring.dart';
import '../location/delivery_point.dart';
import '../restaurant/ember.dart';
import '../restaurant/item_row.dart' show ItemTag, itemTag;
import '../restaurant/page_states.dart' show RestaurantInstead, insteadAt;
import '../restaurant/top_bar.dart';
import 'item_footer.dart';
import 'item_note.dart';
import 'item_photo.dart';
import 'item_route.dart';
import 'option_group.dart';

/// An item's page (CU §9.4), over the menu it was read with: its photo and
/// words, its groups, the note, and «أضف» with the exact price. With [lineKey]
/// it changes that line of the cart («تعديل», CU §10.1).
class ItemScreen extends ConsumerStatefulWidget {
  const ItemScreen({
    super.key,
    required this.restaurantId,
    required this.itemId,
    this.lineKey,
  });

  final String restaurantId;
  final String itemId;

  /// The [CartLine.key] of the line it changes, or null to add one.
  final String? lineKey;

  @override
  ConsumerState<ItemScreen> createState() => _ItemScreenState();
}

typedef _Window = CustomerRestaurantPageDtoOutputMenuInnerWindow;

class _ItemScreenState extends ConsumerState<ItemScreen>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  final _view = GlobalKey();
  final _words = GlobalKey();
  final _name = GlobalKey();
  final _noteAt = GlobalKey();
  final _addAt = GlobalKey();
  final _groupAt = <String, GlobalKey>{};
  final _note = TextEditingController();
  late final _shake = AnimationController(vsync: this, duration: _shakes);

  /// How much of the top bar's ground and of its name is there, 0 to 1.
  final _bar = ValueNotifier((ground: 0.0, name: 0.0));

  /// The last read that had the item: it stays when the menu loses it.
  RestaurantPage? _page;
  _Window? _window;
  ItemChoice? _choice;

  /// Whether «أضف» was pressed with a choice missing.
  bool _tried = false;

  /// The group whose maximum was pressed over, and how many times.
  (String, int)? _full;

  /// While it is being added, and once it is: the page is leaving.
  bool _adding = false;

  /// Whether the phone could not keep it at the last press.
  bool _failed = false;

  /// How many are asked for. Fewer are shown while an equal line of the cart
  /// leaves less room, which another letter of the note may end.
  int _asked = 1;
  int _held = 0;

  static const _shakes = Duration(milliseconds: 420);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_measure);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context) case final ItemRoute route) {
      route.photoInPlace = () =>
          !_scroll.hasClients || _scroll.offset <= FoxSpace.xs;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _note.dispose();
    _shake.dispose();
    _bar.dispose();
    super.dispose();
  }

  // The top bar.

  double get _headHeight => PageBar.heightOf(context);

  /// Where [key] is in the page's view, from its top.
  Rect? _at(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final view = _view.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || view == null || !box.attached || !box.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero, ancestor: view) & box.size;
  }

  /// The bar's ground is there before the words reach it, and its name once
  /// the page's own is behind it.
  void _measure() {
    if (!mounted) return;
    final words = _at(_words);
    final name = _at(_name);
    if (words == null || name == null) return;
    final head = _headHeight;
    _bar.value = (
      ground: share(head + _barNear, words.top, _barNear),
      name: share(head, name.bottom, _nameWay),
    );
  }

  static const _barNear = 6.0;
  static const _nameWay = 20.0;

  // The choice.

  /// Takes what was read: the choice moves to the item as it is now, without
  /// what can no longer be chosen.
  void _take(RestaurantPage? page) {
    if (page == null || identical(page, _page)) return;
    for (final category in page.menu) {
      for (final item in category.items) {
        if (item.id != widget.itemId) continue;
        _page = page;
        _window = category.window;
        _choice = _choice?.on(item) ?? _first(item);
        return;
      }
    }
  }

  ItemChoice _first(MenuItem item) {
    final line = ref
        .read(cartProvider)
        .value
        ?.cart
        ?.lines
        .where((line) => line.key == widget.lineKey)
        .firstOrNull;
    if (line == null) return ItemChoice(item);
    final choice = ItemChoice.ofLine(item, line);
    _asked = choice.quantity;
    _note.text = choice.note;
    // A choice of the line is gone: the page opens on what it asks for, or on
    // where the choice was.
    final missing = choice.incompleteGroups.firstOrNull;
    final lost = item.optionGroups
        .where(
          (group) => group.options.any(
            (each) => !each.available && line.optionIds.contains(each.id),
          ),
        )
        .firstOrNull;
    if (missing ?? lost case final group?) {
      _tried = missing != null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_groupAt[group.id] case final at? when mounted) {
          unawaited(_bring(at, atOnce: true));
        }
      });
    }
    return choice;
  }

  void _toggle(OptionGroup group, String option) {
    final press = _choice!.toggle(group, option);
    if (press == OptionPress.kept) return;
    setState(() {
      _full = press == OptionPress.full
          ? (group.id, _full?.$1 == group.id ? _full!.$2 + 1 : 1)
          : null;
    });
  }

  void _write(String note) {
    final choice = _choice!;
    setState(() => choice.note = note);
    // At each letter: the field's own way to its cursor stops the one before.
    if (choice.noteHasPhone) unawaited(_showRefusal());
  }

  /// Brings the reason in sight: it stands under the note, where the footer
  /// over the keyboard would hide it.
  Future<void> _showRefusal() async {
    await WidgetsBinding.instance.endOfFrame;
    final at = _noteAt.currentContext;
    if (at == null || !at.mounted) return;
    await Scrollable.ensureVisible(
      at,
      duration: MediaQuery.disableAnimationsOf(at)
          ? Duration.zero
          : FoxMotion.swap,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  // Adding.

  /// Brings [key] under the top bar, as far as the page goes.
  Future<void> _bring(GlobalKey key, {bool atOnce = false}) async {
    // The marks may have made the page longer.
    await WidgetsBinding.instance.endOfFrame;
    final at = _at(key);
    if (!mounted || at == null) return;
    final position = _scroll.position;
    // Its own space over it goes under the bar's edge, with nothing cut there.
    final to = (position.pixels + at.top - _headHeight).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((to - position.pixels).abs() < 1) return;
    if (atOnce || MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(to);
    } else {
      await position.animateTo(to, duration: _glide.time, curve: _glide);
    }
  }

  static final _glide = SpringCurve(FoxMotion.sheet);

  Future<void> _miss(ItemChoice choice) async {
    // The keyboard would hide what is missing.
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _full = null;
    });
    await _bring(_groupAt[choice.incompleteGroups.first.id]!);
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    unawaited(_shake.forward(from: 0));
  }

  Future<void> _add() async {
    final choice = _choice!;
    if (_adding) return;
    if (!choice.whole) return _miss(choice);
    if (choice.noteHasPhone) return _showRefusal();
    final l10n = AppLocalizations.of(context);
    final view = View.of(context);
    final page = _page!;
    final cart = ref.read(cartProvider.notifier);
    final line = choice.toLine();
    final key = widget.lineKey;
    _adding = true;
    if (_failed) setState(() => _failed = false);
    final embers = ref.read(embersProvider);
    final from = _middle(_addAt);
    var saved = false;
    CartPut? put;
    try {
      saved = key != null && await cart.replace(key, line);
      if (!saved) {
        if (!mounted) return;
        put = await putInCart(
          context,
          ref,
          restaurantId: page.id,
          restaurantName: page.nameAr,
          line: line,
        );
        if (put == CartPut.left) {
          _adding = false;
          return;
        }
      }
    } on Object {
      // The phone's own store failed: the page stays, and can be tried again.
      _adding = false;
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        saved
            ? l10n.customerSavedInCart(line.name)
            : l10n.customerAddedToCart(line.name),
        TextDirection.rtl,
      ),
    );
    // Meanwhile the phone's own way back may have closed it, or a notification
    // put another page over it.
    final route = ModalRoute.of(context)!;
    if (route.isCurrent) {
      _leave();
      // Over the menu, which it comes back to.
      if (put == CartPut.added && from != null) embers.fly(from);
    } else if (route.isActive) {
      setState(() => _adding = false);
    }
  }

  static Offset? _middle(GlobalKey key) =>
      switch (key.currentContext?.findRenderObject()) {
        final RenderBox box when box.hasSize => box.localToGlobal(
          box.size.center(Offset.zero),
        ),
        _ => null,
      };

  void _leave() => context.canPop()
      ? context.pop()
      : context.go('/restaurants/${widget.restaurantId}');

  @override
  Widget build(BuildContext context) {
    final read = ref.watch(restaurantPageProvider(widget.restaurantId));
    final carts = ref.watch(cartProvider);
    // The line it changes is in the cart, which is read first.
    if (carts.hasValue || carts.hasError || widget.lineKey == null) {
      _take(read.value?.body);
    }
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Scaffold(
      backgroundColor: colors.canvas,
      body: switch (_choice) {
        final choice? => _item(context, choice, read, carts.value?.cart),
        null => _without(context, read),
      },
    );
  }

  /// Before the item is read, or when it cannot be.
  Widget _without(
    BuildContext context,
    AsyncValue<Browsed<RestaurantPage>?> read,
  ) {
    final l10n = AppLocalizations.of(context);
    // No menu is read without a place that is served.
    final unread = !read.hasError && read.value == null;
    final place = ref.watch(deliveryPointProvider);
    final instead = unread ? insteadAt(place) : null;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageTop(title: ''),
          Expanded(
            child:
                read.isLoading ||
                    unread && (instead == null || place is PointRestoring)
                ? Center(child: FoxLoader(label: l10n.customerItemLoading))
                : instead != null
                ? RestaurantInstead(
                    why: instead,
                    onRetry: () {
                      unawaited(
                        ref.read(deliveryPointProvider.notifier).retry(),
                      );
                      ref.invalidate(
                        restaurantPageProvider(widget.restaurantId),
                      );
                    },
                    onBrowse: () => context.go('/'),
                  )
                : Center(
                    child: SingleChildScrollView(
                      child: read.hasError
                          ? EmptyPart(
                              scene: FoxScene.offline,
                              title: l10n.customerItemFailed,
                              line: l10n.customerItemFailedLine,
                              action: l10n.customerRetry,
                              onAction: () => ref.invalidate(
                                restaurantPageProvider(widget.restaurantId),
                              ),
                            )
                          : EmptyPart(
                              scene: FoxScene.noResults,
                              title: l10n.customerUnavailable,
                              line: l10n.customerItemGoneLine,
                              action: l10n.customerShowMenu,
                              // Over the cart, the menu is not what is behind.
                              onAction: widget.lineKey == null
                                  ? _leave
                                  : () => context.pushReplacement(
                                      '/restaurants/${widget.restaurantId}',
                                    ),
                            ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context,
    ItemChoice choice,
    AsyncValue<Browsed<RestaurantPage>?> read,
    Cart? cart,
  ) {
    final l10n = AppLocalizations.of(context);
    final item = choice.item;
    final gone = read.hasValue && !identical(read.value?.body, _page);
    final blocked = gone
        ? l10n.customerUnavailable
        : itemBlock(l10n, item, _window) ??
              restaurantBlock(l10n, _page!, ref.watch(clockProvider)()) ??
              // CU-9: a line of a stopped order is read only.
              (widget.lineKey == null || cart == null
                  ? null
                  : blockOf(
                      l10n,
                      cart: cart,
                      quote: switch (ref.watch(cartQuoteProvider).value) {
                        final asked?
                            when asked.isOf(
                              cart,
                              shownPlace(ref.watch(deliveryPointProvider)),
                            ) =>
                          asked.quote,
                        _ => null,
                      },
                      stop: ref.watch(stopMessageProvider),
                      now: ref.watch(clockProvider)(),
                    )?.card?.text);
    // As it leaves, what it just added does not count.
    if (!_adding) {
      _held = choice.heldIn(cart, widget.restaurantId, editing: widget.lineKey);
      final most = math.max(1, maxQuantity - _held);
      choice.quantity = math.min(_asked, most);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final sum = choice.linePrice;
    final amount = sum == null
        ? null
        : fromLeft(l10n.formatMoney(sum, item.price!.currency));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            key: _view,
            fit: StackFit.expand,
            children: [
              SingleChildScrollView(
                key: const Key('item-page'),
                controller: _scroll,
                child: _body(
                  context,
                  choice,
                  open: blocked == null,
                  gone: gone,
                ),
              ),
              if (item.photoKey != null)
                const Align(
                  alignment: Alignment.topCenter,
                  child: PhotoShade(),
                ),
              Align(
                alignment: Alignment.topCenter,
                child: PageBar(
                  nameKey: const Key('item-top-name'),
                  name: item.name,
                  shown: _bar,
                  onBack: _leave,
                ),
              ),
            ],
          ),
        ),
        ItemFooter(
          quantity: choice.quantity,
          most: math.max(0, maxQuantity - _held),
          held: _held,
          amount: amount == null || !choice.isFrom
              ? amount
              : l10n.customerFromPrice(amount),
          saves: widget.lineKey != null,
          blocked: blocked,
          stuck: choice.whole && sum == null ? l10n.customerUnavailable : null,
          failed: _failed,
          onQuantity: (quantity) => setState(() => _asked = quantity),
          onAdd: _add,
          addAt: _addAt,
        ),
      ],
    );
  }

  Widget _body(
    BuildContext context,
    ItemChoice choice, {
    required bool open,
    required bool gone,
  }) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final item = choice.item;
    final photo = item.photoKey;
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            FoxSpace.lg,
            photo == null
                ? _headHeight + FoxSpace.sm
                : shortPhone(context)
                ? FoxSpace.md
                : FoxSpace.xl,
            FoxSpace.lg,
            FoxSpace.xs,
          ),
          child: _Words(key: _words, nameKey: _name, choice: choice),
        ),
        for (final group in item.optionGroups)
          Padding(
            key: _groupAt.putIfAbsent(group.id, GlobalKey.new),
            padding: const EdgeInsets.fromLTRB(
              FoxSpace.lg,
              FoxSpace.lg,
              FoxSpace.lg,
              0,
            ),
            child: OptionGroupCard(
              group: group,
              choice: choice,
              missed: _tried && choice.incompleteGroups.contains(group),
              fullPresses: _full?.$1 == group.id ? _full!.$2 : 0,
              shake: _shake,
              onPressed: open ? (option) => _toggle(group, option) : null,
            ),
          ),
        // Nothing to say to a restaurant that takes no order of it.
        if (open)
          Padding(
            key: _noteAt,
            padding: const EdgeInsets.fromLTRB(
              FoxSpace.lg,
              FoxSpace.xl,
              FoxSpace.lg,
              FoxSpace.xl,
            ),
            child: ItemNote(
              controller: _note,
              refused: choice.noteHasPhone,
              onChanged: _write,
            ),
          )
        else
          const SizedBox(height: FoxSpace.xl),
      ],
    );
    if (photo == null) return page;
    final high = itemPhotoHeight(context);
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: high,
          child: _TopPhoto(
            photoKey: photo,
            height: high,
            scroll: _scroll,
            grey: gone || !item.available,
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: high - photoOverlap),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.canvas,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(FoxRadius.xl),
              ),
            ),
            child: page,
          ),
        ),
      ],
    );
  }
}

/// The photo over the page: it goes up slower than the words that cover it,
/// and leaves its place empty while it travels.
class _TopPhoto extends StatelessWidget {
  const _TopPhoto({
    required this.photoKey,
    required this.height,
    required this.scroll,
    required this.grey,
  });

  final String photoKey;
  final double height;
  final ScrollController scroll;
  final bool grey;

  static const _lag = 0.35;

  @override
  Widget build(BuildContext context) {
    final picture = ItemPhoto(
      key: const Key('item-photo'),
      photoKey: photoKey,
      grey: grey,
      width: MediaQuery.sizeOf(context).width,
      height: height,
    );
    final moving = AnimatedBuilder(
      animation: scroll,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          scroll.hasClients ? math.max(0, scroll.offset) * _lag : 0,
        ),
        child: child,
      ),
      child: picture,
    );
    return switch (ModalRoute.of(context)) {
      final ItemRoute route => ValueListenableBuilder(
        valueListenable: route.flying,
        child: moving,
        builder: (context, flying, child) =>
            Visibility.maintain(visible: !flying, child: child!),
      ),
      _ => moving,
    };
  }
}

/// The badge, the name, the words and the price.
class _Words extends StatelessWidget {
  const _Words({super.key, required this.nameKey, required this.choice});

  final GlobalKey nameKey;
  final ItemChoice choice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final item = choice.item;
    final price = fromLeft(
      l10n.formatMoney(
        choice.unitPrice ?? item.price!.amount,
        item.price!.currency,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: FoxSpace.xs,
      children: [
        if (itemTag(l10n, colors, item.badge) case (final words, final ground))
          ItemTag(words, key: const Key('item-badge'), ground: ground),
        Semantics(
          header: true,
          child: Text(
            item.name,
            key: nameKey,
            style: FoxType.heading.copyWith(color: colors.text),
          ),
        ),
        if (item.description case final description?)
          Text(description, style: FoxType.body.copyWith(color: colors.text2)),
        Text(
          choice.isFrom ? l10n.customerFromPrice(price) : price,
          style: FoxType.name.copyWith(color: colors.text),
        ),
      ],
    );
  }
}
