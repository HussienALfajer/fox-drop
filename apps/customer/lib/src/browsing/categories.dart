import 'package:core_api/core_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../location/delivery_point.dart';
import 'browse_cache.dart';

typedef Category = CustomerCategoriesDtoOutputCategoriesInner;

/// The active categories in the panel's order (AP §9.13, CU §8.1), public
/// like the list. A failed read is read again with `ref.invalidate`. CU
/// §4.5: the last good read is kept for every account and point, shown
/// first and offline (`browse_cache.dart`).
final categoriesProvider = StreamProvider.autoDispose<List<Category>>((
  ref,
) async* {
  // Disposed before its first turn.
  if (!ref.mounted) return;
  final api = ref.watch(coreApiProvider).getCustomerApi();
  // After a failed zone check only the kept read is shown, as home's.
  final offline = ref.watch(
    deliveryPointProvider.select(
      (state) => switch (shownPlace(state)) {
        PointUnavailable(failure: null) => true,
        _ => false,
      },
    ),
  );
  final answers = browse<CustomerCategoriesDtoOutput>(
    ref,
    key: browseCategoriesKey,
    accountId: null,
    point: null,
    offline: offline,
    read: () async => (await api.customerCategoriesList()).data!,
    encode: (body) => standardSerializers.serializeWith(
      CustomerCategoriesDtoOutput.serializer,
      body,
    ),
    decode: (json) => standardSerializers.deserializeWith(
      CustomerCategoriesDtoOutput.serializer,
      json,
    )!,
    seen: (_, _) {},
  );
  await for (final answer in answers) {
    yield answer.body.categories.toList();
  }
});

/// The category that filters the home in place (CU §8.1), or null for «الكل».
/// It belongs to the open home, so a new start begins with every restaurant.
class ChosenCategory extends Notifier<String?> {
  @override
  String? build() => null;

  /// Chooses [id]; the chosen one again, or null, goes back to «الكل», with no
  /// quick filter left.
  void choose(String? id) {
    state = id == state ? null : id;
    if (state == null) ref.read(homeFiltersProvider.notifier).clear();
  }

  /// Chooses [id], which stays when it is chosen already.
  void show(String id) => state = id;
}

final chosenCategoryProvider = NotifierProvider<ChosenCategory, String?>(
  ChosenCategory.new,
);

/// The quick filters of the home's list (CU §8.1).
enum HomeFilter { open, free, offers }

/// The quick filters that are on; they work together.
class HomeFilters extends Notifier<Set<HomeFilter>> {
  @override
  Set<HomeFilter> build() => const {};

  void toggle(HomeFilter filter) => state = state.contains(filter)
      ? state.difference({filter})
      : {...state, filter};

  void clear() => state = const {};
}

final homeFiltersProvider = NotifierProvider<HomeFilters, Set<HomeFilter>>(
  HomeFilters.new,
);
