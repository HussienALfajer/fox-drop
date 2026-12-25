import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_check.dart';
import 'auth_party.dart';
import 'countries.dart';
import 'reads.dart';
import 'session.dart';
import 'sign_in.dart';

/// The device's id that survives a reinstall, a UUID, or null when the
/// platform gives none.
typedef StableDeviceId = Future<String?> Function();

/// No stable id: the installation's id is used.
Future<String?> noStableDeviceId() async => null;

/// One app's sign-in and session providers. An app makes one, as a top-level
/// `final`, with its [AuthParty]; tests override [store], [device], [launch]
/// and [appCheck].
class AuthScope {
  AuthScope({
    required AuthParty Function(Ref ref) party,
    this.offersOperationsCode = false,
    DateTime Function()? clock,
    this.refreshAhead = const Duration(minutes: 1),
    this.refreshTryTimeout = const Duration(seconds: 3),
    this.refreshRetryWindow = const Duration(seconds: 7),
    this.refreshRetryPause = const Duration(milliseconds: 500),
  }) : _party = party,
       clock = clock ?? DateTime.now;

  final AuthParty Function(Ref ref) _party;

  /// The captain and restaurant apps offer «لديّ رمز من العمليات» when no code
  /// can be sent (RA §5.2, CA §4.9); the customer app does not.
  final bool offersOperationsCode;

  final DateTime Function() clock;

  /// How long before its expiry the access token is renewed.
  final Duration refreshAhead;

  /// How long one refresh try waits for its answer before it counts as lost.
  final Duration refreshTryTimeout;

  /// A refresh with no answer is tried again with the same token only while
  /// this much time has passed since its first try: the server accepts the
  /// same token again for 10 seconds after its first use (the identity
  /// module's REFRESH_RETRY_GRACE_SECONDS), and a later try is a reuse that
  /// ends the session. A try started before the window ends reaches the
  /// server well within the grace.
  final Duration refreshRetryWindow;

  /// The wait between two tries.
  final Duration refreshRetryPause;

  late final party = Provider<AuthParty>(_party);

  /// The App Check token source of the code requests: none by default; the
  /// app's `main` overrides it with [startAppCheck]'s, and tests with a fake.
  final appCheck = Provider<AppCheckToken>((ref) => noAppCheckToken);

  /// The device id that survives a reinstall (slice 2.25d, docs/domain/08):
  /// none by default, so the session keeps the installation's own id; the
  /// customer app overrides it, so a block follows the phone.
  final stableDeviceId = Provider<StableDeviceId>((ref) => noStableDeviceId);

  final store = Provider<SecureStore>((ref) => PlatformSecureStore());

  /// The device's values that are not secret: [lastCountry].
  final device = Provider<DeviceStore>((ref) => PreferencesDeviceStore());

  /// The country the app starts the phone field with when no number was used
  /// on this device: none by default; the customer app overrides it with the
  /// `phoneDefaultCountry` of its selected point (CU §5.2 item 1). It may
  /// arrive late.
  final defaultCountry = Provider<String?>((ref) => null);

  late final lastCountry = AsyncNotifierProvider<LastCountry, String?>(
    () => LastCountry(this),
  );

  /// The country the phone field starts with: the last one used, then the one
  /// the app was given, then Syria.
  late final startingCountry = Provider<String>(
    (ref) => ref.watch(lastCountry).value ?? ref.watch(defaultCountry) ?? 'SY',
  );

  /// Opens a `tel:` or WhatsApp link; false when nothing could open it.
  final launch = Provider<Future<bool> Function(Uri)>(
    (ref) =>
        (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
  );

  late final session = AsyncNotifierProvider<SessionController, SessionState>(
    () => SessionController(this),
  );

  late final signIn =
      NotifierProvider.autoDispose<SignInController, SignInState>(
        () => SignInController(this),
      );

  /// The support numbers (AP §9.13 contact info). The screens show no number
  /// while the read fails, so it is read again.
  late final contact = FutureProvider.autoDispose<SupportContact>(
    (ref) => ref.readAgainOnFailure(() => ref.watch(party).contact()),
  );

  /// The interceptor for the app's client [dio], which must be another client
  /// than [party]'s.
  AuthInterceptor interceptor(Ref ref, Dio dio) =>
      AuthInterceptor(() => ref.read(session.notifier), dio);
}
