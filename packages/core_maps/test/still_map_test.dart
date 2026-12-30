import 'dart:async';
import 'dart:convert';

import 'package:core_maps/core_maps.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// A picture of one point.
final _picture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// MapLibre in a test: [drawn] says whether streets are on it, and [takes]
/// how a picture is taken.
class _Phone extends MapLibrePlatform {
  static bool drawn = false;
  static Future<Uint8List> Function() takes = _atOnce;
  static Future<Uint8List> _atOnce() async => _picture;
  int pictures = 0;

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    OnPlatformViewCreatedCallback onPlatformViewCreated,
    Set<Object?>? gestureRecognizers,
  ) => _View(() => onPlatformViewCreated(0));

  @override
  Future<void> initPlatform(int id) async {}

  @override
  Future<List<dynamic>> queryRenderedFeaturesInRect(
    Rect rect,
    List<String> layerIds,
    String? filter,
  ) async => drawn ? ['a street'] : [];

  @override
  Future<Uint8List> takeSnapshot({int? width, int? height}) async {
    pictures++;
    return takes();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _View extends StatefulWidget {
  const _View(this.created);

  final VoidCallback created;

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  @override
  void initState() {
    super.initState();
    widget.created();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  late List<_Phone> maps;
  late MapLibrePlatform Function() before;

  setUp(() {
    maps = [];
    before = MapLibrePlatform.createInstance;
    MapLibrePlatform.createInstance = () {
      final map = _Phone();
      maps.add(map);
      return map;
    };
    _Phone.drawn = false;
    _Phone.takes = _Phone._atOnce;
  });
  tearDown(() => MapLibrePlatform.createInstance = before);

  // The pictures are kept from one map to the next, by the look too.
  Future<void> show(WidgetTester tester, {MapLook look = MapLook.day}) async {
    final still = maplibreStillMap(
      (look) => 'https://example.test/maps/style-${look.name}.json',
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: still(
            look: look,
            frame: const MapFrame(
              MapCamera(GeoPoint(36.58, 37.04), 16),
              Size(300, 120),
            ),
            ground: const Color(0xFF202020),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> idle(WidgetTester tester) async {
    maps.last.onMapIdlePlatform(null);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('its picture is taken once its streets are drawn', (
    tester,
  ) async {
    await show(tester);
    _Phone.drawn = true;
    await idle(tester);
    expect(find.byType(Image), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    expect(maps, hasLength(1));
  });

  testWidgets('a map at rest with nothing on it is never kept as a picture', (
    tester,
  ) async {
    await show(tester);
    await idle(tester);
    expect(find.byType(Image), findsNothing);
    expect(maps.single.pictures, 0);
    // What was on its way came after all.
    _Phone.drawn = true;
    await idle(tester);
    expect(find.byType(Image), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    expect(maps, hasLength(1));
  });

  testWidgets('at rest without its streets it is made anew, less and less', (
    tester,
  ) async {
    await show(tester);
    for (final (made, wait) in [5, 10, 20, 40, 40].indexed) {
      await idle(tester);
      await tester.pump(Duration(seconds: wait - 1));
      expect(maps, hasLength(made + 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(maps, hasLength(made + 2));
    }
    _Phone.drawn = true;
    await idle(tester);
    expect(find.byType(Image), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    expect(maps, hasLength(6));
  });

  testWidgets('one that never comes to rest has 40 seconds', (tester) async {
    await show(tester);
    await tester.pump(const Duration(seconds: 39));
    expect(maps, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(maps, hasLength(2));
  });

  testWidgets('a picture on its way is waited for', (tester) async {
    final picture = Completer<Uint8List>();
    _Phone.drawn = true;
    _Phone.takes = () => picture.future;
    await show(tester);
    await tester.pump(const Duration(seconds: 38));
    await idle(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(maps, hasLength(1));
    picture.complete(_picture);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('what a replaced map answers late changes nothing', (
    tester,
  ) async {
    final late = Completer<Uint8List>();
    _Phone.drawn = true;
    _Phone.takes = () => late.future;
    await show(tester);
    await idle(tester);
    await tester.pump(const Duration(seconds: 40));
    await tester.pump();
    expect(maps, hasLength(2));
    late.completeError(PlatformException(code: 'MAP_DISPOSED'));
    await tester.pump();
    // The ground still covers the new one.
    expect(find.byType(ColoredBox), findsOneWidget);
    _Phone.takes = _Phone._atOnce;
    await idle(tester);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a picture that fails is taken again, from the map that stays', (
    tester,
  ) async {
    _Phone.drawn = true;
    _Phone.takes = () async => throw PlatformException(code: 'SNAPSHOT_ERROR');
    await show(tester);
    await idle(tester);
    for (final (failed, wait) in [5, 10, 20, 40, 40].indexed) {
      expect(maps.single.pictures, failed + 1);
      expect(find.byType(ColoredBox), findsNothing);
      await tester.pump(Duration(seconds: wait));
      await tester.pump();
    }
    _Phone.takes = _Phone._atOnce;
    await tester.pump(const Duration(seconds: 40));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(maps, hasLength(1));
  });

  testWidgets('a map that rests empty again does not wait longer', (
    tester,
  ) async {
    await show(tester);
    await idle(tester);
    await tester.pump(const Duration(seconds: 3));
    await idle(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(maps, hasLength(2));
  });

  testWidgets('a page that is left asks for nothing more', (tester) async {
    await show(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
    expect(maps, hasLength(1));
  });
}
