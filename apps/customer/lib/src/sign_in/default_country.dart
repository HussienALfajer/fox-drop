import 'package:core_auth/core_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../device.dart';
import '../location/delivery_point.dart';

/// The country the sign-in's phone field starts with, from the city of the
/// selected point (CU §5.2 item 1); null without a point or in a city that
/// sets none. `main.dart` gives it to `customerAuth` as its `defaultCountry`,
/// which comes after the last country used and is read only while the sign-in
/// is on.
String? cityPhoneCountry(Ref ref) => ref.watch(_cityPhoneCountry).value;

final _cityPhoneCountry = FutureProvider<String?>((ref) {
  final point = ref.watch(
    deliveryPointProvider.select(
      (state) => state is PointChecked ? state.point : null,
    ),
  );
  if (point == null) return null;
  return ref.readAgainOnFailure(() async {
    final answer = await ref
        .watch(coreApiProvider)
        .getCustomerApi()
        .customerPlatformGet(
          version: appVersion,
          latitude: '${point.latitude}',
          longitude: '${point.longitude}',
        );
    return answer.data?.phoneDefaultCountry?.name;
  });
});
