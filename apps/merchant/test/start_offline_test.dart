import 'dart:convert';

import 'package:core_alerts/testing.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_push/testing.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:core_storage/core_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/src/api.dart';
import 'package:merchant/src/app.dart';
import 'package:merchant/src/auth.dart';
import 'package:merchant/src/board/alerts.dart';
import 'package:merchant/src/board/board_screen.dart';
import 'package:merchant/src/device.dart';
import 'package:merchant/src/push.dart';

import 'board_fixtures.dart';

const _id = '00000000-0000-4000-8000-000000000001';

const _paths = [
  '/v1/merchant/auth/session',
  '/v1/merchant/orders',
  '/v1/merchant/terms',
  '/v1/merchant/platform',
  '/v1/merchant/emergency-stop',
];

/// The board waits for the session's details (`merchantSessionProvider`), so
/// a device that starts without a connection must read them again until the
/// server answers, and say meanwhile that no order arrives (RA §4.7).
void main() {
  for (final outage in [
    const Duration(seconds: 1),
    const Duration(minutes: 1),
  ]) {
    testWidgets(
      'a start ${outage.inSeconds} s without the server says so, then gets its '
      'orders',
      (tester) async {
        final server = FakeServer();
        final transport = FakeTransport();
        for (final path in _paths) {
          server.on(path, [const FakeAnswer.none()]);
        }
        final container = appContainer(
          overrides: [
            authApiProvider.overrideWithValue(server.client()),
            coreApiProvider.overrideWith((ref) {
              final api = server.client();
              api.dio.interceptors.add(merchantAuth.interceptor(ref, api.dio));
              return api;
            }),
            merchantAuth.store.overrideWithValue(
              MemorySecureStore({
                'session': jsonEncode({
                  'accessToken': 'access-0',
                  'accessTokenExpiresAt': DateTime.now()
                      .add(const Duration(hours: 1))
                      .toUtc()
                      .toIso8601String(),
                  'refreshToken': 'refresh-0',
                  'accountId': _id,
                }),
              }),
            ),
            appVersionProvider.overrideWith((ref) async => '0.1.0'),
            realtimeTransportProvider.overrideWithValue(transport),
            ringerProvider.overrideWithValue(FakeRinger()),
            alertsProvider.overrideWithValue(FakeAlerts()),
            keepScreenOnProvider.overrideWithValue((on) {}),
            pushProvider.overrideWithValue(FakePush()),
            notificationPermissionProvider.overrideWithValue(
              FakeNotificationPermission(allowed: true),
            ),
            deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
          ],
        );
        await tester.pumpWidget(
          TestScope(container: container, child: const MerchantApp()),
        );
        Future<void> seconds(int count) async {
          for (var i = 0; i < count; i++) {
            await tester.pump(const Duration(seconds: 1));
          }
        }

        final offline = find.byKey(const Key('offline'));
        await seconds(outage.inSeconds);
        final toldOffline = offline.evaluate().length;
        server
          ..on('/v1/merchant/auth/session', [
            const FakeAnswer(200, {
              'accountId': _id,
              'restaurantId': _id,
              'role': 'owner',
              'name': 'سامر',
              'deviceNamed': true,
              'sessionId': _id,
            }),
          ])
          ..on('/v1/merchant/orders', [
            FakeAnswer(200, boardJson([orderJson()])),
          ])
          ..on('/v1/merchant/terms', [
            const FakeAnswer(200, {
              'version': 1,
              'body': 'شروط الشراكة',
              'publishedAt': '2026-11-08T09:00:00.000Z',
              'pending': false,
            }),
          ])
          ..on('/v1/merchant/platform', [
            const FakeAnswer(200, {'updateNeed': 'none', 'maintenance': false}),
          ])
          ..on('/v1/merchant/emergency-stop', [
            const FakeAnswer(200, {'active': false, 'startedAt': null}),
          ]);
        await seconds(6);
        transport.send('merchant:$_id', const RealtimeUp(recovered: true));
        await seconds(1);

        final shown = find.textContaining('جديدة (1)').evaluate().length;
        final stillOffline = offline.evaluate().length;
        // Ended before the checks, so a failure leaves no timer behind.
        await tester.pumpWidget(const SizedBox());
        expect(toldOffline, 1);
        expect((shown: shown, offline: stillOffline), (shown: 1, offline: 0));
      },
    );
  }
}
