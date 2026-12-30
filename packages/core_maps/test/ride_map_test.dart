import 'package:core_maps/core_maps.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// MapLibre in a test: what was asked of it, in order.
class _Phone extends MapLibrePlatform {
  final asked = <String>[];
  final written = <Map<String, dynamic>>[];
  final layers = <String, (String below, Map<String, dynamic> how)>{};
  Map<String, dynamic> options = {};
  bool refuses = false;

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    OnPlatformViewCreatedCallback onPlatformViewCreated,
    Set<Object?>? gestureRecognizers,
  ) {
    options = (creationParams['options'] as Map).cast<String, dynamic>();
    return _View(() => onPlatformViewCreated(0));
  }

  @override
  Future<void> initPlatform(int id) async {}

  @override
  Future<CameraPosition?> updateMapOptions(
    Map<String, dynamic> optionsUpdate,
  ) async {
    options = {...options, ...optionsUpdate};
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation call) {
    final name = '${call.memberName}'.split('"')[1];
    final given = call.positionalArguments;
    asked.add(name);
    if (refuses && name == 'setGeoJsonSource') {
      return Future<void>.error(PlatformException(code: 'SOURCE_NOT_FOUND'));
    }
    switch (name) {
      case 'addGeoJsonSource' || 'setGeoJsonSource':
        written.add(given[1] as Map<String, dynamic>);
      case 'addLineLayer' || 'addSymbolLayer':
        layers[given[1] as String] = (
          '${call.namedArguments[#belowLayerId]}',
          given[2] as Map<String, dynamic>,
        );
    }
    return Future<void>.value();
  }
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

const _a = GeoPoint(36.584, 37.050);
const _b = GeoPoint(36.585, 37.044);

void main() {
  late _Phone phone;
  late MapLibrePlatform Function() before;
  setUp(() {
    before = MapLibrePlatform.createInstance;
    MapLibrePlatform.createInstance = () => phone = _Phone();
  });
  tearDown(() => MapLibrePlatform.createInstance = before);

  final drawing = ValueNotifier(const RideDrawing());
  setUp(() => drawing.value = const RideDrawing(ahead: [_a, _b]));

  Future<void> show(WidgetTester tester, {MapLook look = MapLook.day}) =>
      tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: maplibreRideMap((look) => 'https://a.test/${look.name}.json')(
            look: look,
            colours: RideColours(
              line: Color(look == MapLook.day ? 0xFF03428E : 0xFFFFFAED),
              edge: const Color(0xFFFFFFFF),
              behind: const Color(0xFF5B6B8C),
            ),
            initial: const MapCamera(_a, 15),
            drawing: drawing,
            onReady: (_) {},
            onCamera: (_) {},
          ),
        ),
      );

  Future<void> styled(WidgetTester tester) async {
    phone.onMapStyleLoadedPlatform(null);
    await tester.pump();
    await tester.pump();
  }

  List<String> kinds(Map<String, dynamic> json) => [
    for (final feature in json['features'] as List)
      '${((feature as Map)['properties'] as Map)['kind']}',
  ];

  testWidgets('the lines lie under the names, the way behind first', (
    tester,
  ) async {
    await show(tester);
    await styled(tester);
    expect(phone.layers.keys, [
      'ride-behind',
      'ride-edge',
      'ride-ahead',
      'ride-dotted',
      'ride-rooms',
    ]);
    for (final name in ['behind', 'edge', 'ahead', 'dotted']) {
      expect(phone.layers['ride-$name']!.$1, 'street-names', reason: name);
    }
    expect(phone.layers['ride-ahead']!.$2['line-color'], '#03428e');
    expect(kinds(phone.written.first), ['ahead']);
    expect(phone.asked, contains('setLayerVisibility'));
  });

  testWidgets('nothing is written before the style is there', (tester) async {
    await show(tester);
    drawing.value = const RideDrawing(dotted: [_a, _b]);
    await tester.pump();
    expect(phone.written, isEmpty);
    await styled(tester);
    expect(kinds(phone.written.last), ['dotted']);
    drawing.value = const RideDrawing(
      ahead: [_a, _b],
      behind: [_b, _a],
      rooms: [(at: _a, side: 32)],
    );
    await tester.pump();
    expect(kinds(phone.written.last), ['behind', 'ahead', 'room']);
    final room = (phone.written.last['features'] as List).last as Map;
    // The empty picture is 16 points wide.
    expect((room['properties'] as Map)['size'], 2);
  });

  testWidgets('a write that MapLibre refuses does not stop the next', (
    tester,
  ) async {
    await show(tester);
    await styled(tester);
    phone.refuses = true;
    drawing.value = const RideDrawing(dotted: [_a, _b]);
    await tester.pump();
    phone.refuses = false;
    drawing.value = const RideDrawing(behind: [_a, _b]);
    await tester.pump();
    expect(kinds(phone.written.last), ['behind']);
  });

  testWidgets('a line of one point is no line', (tester) async {
    drawing.value = const RideDrawing(ahead: [_a], behind: [_a]);
    await show(tester);
    await styled(tester);
    expect(kinds(phone.written.last), isEmpty);
  });

  testWidgets('from day to night they are laid again, in its colours', (
    tester,
  ) async {
    await show(tester);
    await styled(tester);
    phone.layers.clear();
    final day = phone;
    await show(tester, look: MapLook.night);
    await tester.pump();
    expect(phone, same(day));
    expect(phone.options['styleString'], 'https://a.test/night.json');
    drawing.value = const RideDrawing(dotted: [_a, _b]);
    final written = phone.written.length;
    await tester.pump();
    // The night's style is still on its way.
    expect(phone.written, hasLength(written));
    await styled(tester);
    expect(phone.layers, hasLength(5));
    expect(phone.layers['ride-ahead']!.$2['line-color'], '#fffaed');
    expect(kinds(phone.written.last), ['dotted']);
  });

  testWidgets('north stays up, and the map says no source of its own', (
    tester,
  ) async {
    await show(tester);
    expect(phone.options['rotateGesturesEnabled'], isFalse);
    expect(phone.options['tiltGesturesEnabled'], isFalse);
    expect(phone.options['compassEnabled'], isFalse);
    expect(phone.options['trackCameraPosition'], isTrue);
  });
}
