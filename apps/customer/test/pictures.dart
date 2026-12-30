// What the layout tests show, drawn: `node scripts/local-run.mjs pictures
// <screen>` runs a screen's layout tests with PICTURES, the folder to draw in.
// In any other run nothing is drawn, and the test sees what it always saw.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _folder = String.fromEnvironment('PICTURES');

/// Whether this run draws.
const drawing = _folder != '';

/// The phone's own bars, and its keyboard by the width of the phone.
const _bar = 24.0;
double _keyboard(Size phone) => phone.width < 390 ? 260 : 300;

/// Points of a picture for each point of the phone.
const _ratio = 2.0;

/// The brand's fonts in place of the tests' squares, and no mark of a debug build.
Future<void> preparePictures() async {
  WidgetsApp.debugAllowBannerOverride = false;
  TestWidgetsFlutterBinding.ensureInitialized().addPersistentFrameCallback(
    _moveKeyboard,
  );
  for (final (start, family) in [
    ('CoFoSansProArabic', FoxType.family),
    ('FoxDropLira', FoxType.signFamily),
  ]) {
    final loader = FontLoader(family);
    for (final weight in ['Book', 'Medium', 'Bold']) {
      final file = File('../../packages/core_ui/fonts/$start-$weight.ttf');
      loader.addFont(
        Future.value(ByteData.sublistView(file.readAsBytesSync())),
      );
    }
    await loader.load();
  }
}

/// In the order of their names: Linux lists a folder in an order of its own.
final _photos = [
  for (final file in Directory(
    '$_folder/../photos',
  ).listSync().cast<File>().toList()..sort((a, b) => a.path.compareTo(b.path)))
    file.readAsBytesSync(),
];

/// The same address is always the same photo, as on the emulator.
ImageProvider photo(String url) => MemoryImage(
  _photos[Uri.parse(url).path.codeUnits.fold(0, (a, b) => a + b) %
      _photos.length],
);

/// A phone of [size]. One that is drawn has the bars of a real one.
void showPhone(WidgetTester tester, Size size) {
  const ratio = drawing ? _ratio : 1.0;
  tester.view
    ..physicalSize = size * ratio
    ..devicePixelRatio = ratio;
  if (drawing) {
    _drawn = tester;
    _up = 0;
    _bars(tester);
    addTearDown(() => _drawn = null);
  }
  addTearDown(tester.view.reset);
}

void _bars(WidgetTester tester) {
  const bar = _bar * _ratio;
  tester.view
    ..viewPadding = const FakeViewPadding(top: bar, bottom: bar)
    ..padding = FakeViewPadding(top: bar, bottom: max(0, _bar - _up) * _ratio)
    ..viewInsets = FakeViewPadding(bottom: _up * _ratio);
}

/// The keyboard over the bottom [height] of the phone, for a test. One that is
/// drawn has its own.
void showKeyboard(WidgetTester tester, double height) {
  if (!drawing) tester.view.viewInsets = FakeViewPadding(bottom: height);
}

/// The test that is drawn, how much of its keyboard is up, and since when.
WidgetTester? _drawn;
double _up = 0;
Duration _before = Duration.zero;

/// Comes with a field that takes the focus and goes with it, in 250 ms.
void _moveKeyboard(Duration now) {
  final past = now - _before;
  _before = now;
  final tester = _drawn;
  if (tester == null) return;
  final whole = _keyboard(_phone(tester));
  final goal = tester.testTextInput.isVisible ? whole : 0.0;
  if (_up == goal) return;
  final step = whole * past.inMilliseconds / 250;
  _up = goal > _up ? min(goal, _up + step) : max(goal, _up - step);
  // Between two frames, as a phone does: the app looks where its field went
  // once the next one is laid out.
  scheduleMicrotask(() {
    if (_drawn != tester) return;
    _bars(tester);
    tester.binding.scheduleFrame();
  });
}

Size _phone(WidgetTester tester) =>
    tester.view.physicalSize / tester.view.devicePixelRatio;

/// The state on the screen as `<look>-<name>.png`: by day and by night on a
/// phone as most have, and on a small one with large text.
Future<void> picture(WidgetTester tester, String name) async {
  if (!drawing) return;
  final small = _phone(tester).width < 390;
  if (small != tester.platformDispatcher.textScaleFactor > 1) return;
  await _rest(tester);
  await _save(tester, '${small ? 'small' : 'day'}-$name');
  if (!small) {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await _rest(tester);
    await _save(tester, 'night-$name');
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    await _rest(tester);
  }
}

/// What moves comes to its place, and the photos and drawings are read.
Future<void> _rest(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (i >= 5 && imageCache.pendingImageCount == 0) return;
  }
}

/// With the shadows, which a test draws as black edges.
Future<T> _shaded<T>(WidgetTester tester, Future<T> Function() draw) async {
  void paintAgain(RenderObject each) {
    each.markNeedsPaint();
    each.visitChildren(paintAgain);
  }

  final view = tester.binding.renderViews.first;
  debugDisableShadows = false;
  paintAgain(view);
  try {
    return await draw();
  } finally {
    debugDisableShadows = true;
    paintAgain(view);
  }
}

/// The app and what the phone draws over it, [scale] of its size.
Future<ui.Image> _screen(WidgetTester tester, double scale) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final app = await layer.toImage(
    Offset.zero & tester.view.physicalSize,
    pixelRatio: scale,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawImage(app, Offset.zero, Paint());
  canvas.scale(scale * _ratio);
  _drawPhone(canvas, _phone(tester));
  return recorder.endRecording().toImage(app.width, app.height);
}

Future<void> _save(WidgetTester tester, String name) =>
    _shaded(tester, () async {
      await tester.pump();
      await tester.runAsync(() async => _write(name, await _screen(tester, 1)));
    });

Future<void> _write(String name, ui.Image image) async {
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(
    '$_folder/${name.replaceAll(RegExp('[ ,:’]+'), '-')}.png',
  ).writeAsBytesSync(png!.buffer.asUint8List());
}

/// What the phone draws over the app: its marks in the colour the app asks for,
/// and the place of its keyboard.
void _drawPhone(Canvas canvas, Size phone) {
  final style = SystemChrome.latestStyle;
  Color ink(Brightness? marks) => marks == Brightness.light
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF000000);
  final top = Paint()..color = ink(style?.statusBarIconBrightness);
  _label(canvas, '9:30', const Offset(16, 5), top.color, 12);
  for (final (i, width) in [12.0, 12.0, 20.0].indexed) {
    canvas.drawRRect(
      RRect.fromLTRBR(
        phone.width - 76 + i * 18,
        7,
        phone.width - 76 + i * 18 + width,
        17,
        const Radius.circular(2),
      ),
      top,
    );
  }
  if (_up > 0) {
    canvas.drawRect(
      Rect.fromLTRB(0, phone.height - _up, phone.width, phone.height),
      Paint()..color = const Color(0xFF8A8F98),
    );
  }
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(phone.width / 2, phone.height - _bar / 2),
        width: 108,
        height: 4,
      ),
      const Radius.circular(2),
    ),
    // Android itself keeps this one apart from what is under it.
    Paint()..color = const Color(0xFF808080),
  );
}

void _label(Canvas canvas, String text, Offset at, Color ink, double size) {
  TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: FoxType.family,
          fontWeight: FontWeight.w500,
          fontSize: size,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )
    ..layout()
    ..paint(canvas, at);
}

/// A movement, one frame of 60 a second after the other: [does] starts it and
/// may ask for frames of its own (a finger that moves), then it goes on for
/// [lasts], and until the app rests, for about a second more at most: a spring's
/// end is where something jumps to its place. Every run
/// looks at each frame for a fault; one that draws leaves the frames beside each
/// other, `film-<name>-<n>.png`, or one in [every] of a long movement.
Future<void> film(
  WidgetTester tester,
  String name,
  Future<void> Function(Future<void> Function() frame) does, {
  Duration lasts = const Duration(milliseconds: 700),
  int every = 1,
}) async {
  final frames = <_Frame>[];
  var count = 0;
  Future<void> frame() async {
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    if (drawing && ++count % every == 0) frames.add(await _Frame.of(tester));
  }

  Future<void> run() async {
    await does(frame);
    for (var i = 0; i < lasts.inMilliseconds ~/ 16; i++) {
      await frame();
    }
    // The fox and a wait mark never rest.
    for (var i = 0; i < 60 && tester.binding.hasScheduledFrame; i++) {
      await frame();
    }
    // The last frame is kept, whichever [every] it falls on.
    while (count % every != 0) {
      await frame();
    }
  }

  if (!drawing) return run();
  await _rest(tester);
  await _shaded(tester, () async {
    await tester.pump();
    frames.add(await _Frame.of(tester));
    await run();
  });
  // Before an app that the movement itself opens, the screen has no size yet.
  final height = frames.last.image.height;
  frames.removeWhere((each) => each.image.height != height);
  await tester.runAsync(() => _strip(name, frames, every * 16));
}

class _Frame {
  _Frame(this.image, this.points);

  static const width = 160.0;

  /// The screen now, small. The time that passes meanwhile is the computer's,
  /// not the movement's: a photo is read in it.
  static Future<_Frame> of(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 4));
        final image = await _screen(
          tester,
          width / tester.view.physicalSize.width,
        );
        final bytes = await image.toByteData();
        return _Frame(image, bytes!.buffer.asUint8List());
      }))!;

  final ui.Image image;
  final Uint8List points;

  /// The share of the points, one in three, that are not as in [other].
  double differs(_Frame other) {
    var (all, changed) = (0, 0);
    for (var at = 0; at < points.length; at += 12, all++) {
      if (_far(at, other)) changed++;
    }
    return changed / all;
  }

  bool _far(int at, _Frame other) {
    for (var c = 0; c < 3; c++) {
      if ((points[at + c] - other.points[at + c]).abs() > 24) return true;
    }
    return false;
  }

  /// The share of the points that are here for one frame alone: neither as
  /// [before] nor as [after], which are the same.
  double alone(_Frame before, _Frame after) {
    var (all, flashes) = (0, 0);
    for (var at = 0; at < points.length; at += 12, all++) {
      if (_far(at, before) && _far(at, after) && !before._far(at, after)) {
        flashes++;
      }
    }
    return flashes / all;
  }
}

/// The frames from the first change to the one that is as the last, twelve in a
/// row, three rows a picture. Over each: when, and how much of it changed; in red
/// one that shows something else than the frames around it, which `flashes.txt`
/// names too.
Future<void> _strip(String name, List<_Frame> frames, int apart) async {
  final change = [
    0.0,
    for (var i = 1; i < frames.length; i++) frames[i].differs(frames[i - 1]),
  ];
  final alone = [
    0.0,
    for (var i = 1; i < frames.length - 1; i++)
      frames[i].alone(frames[i - 1], frames[i + 1]),
    0.0,
  ];
  // Letters that pass over each other give up to 2.3 times the frames beside
  // them, a part gone for one frame 7 times (measured, 2026-12-29).
  bool flashes(int i) =>
      alone[i] > 0 &&
      alone[i] > 4 * max(0.002, max(alone[i - 1], alone[i + 1]));
  final from = max(0, change.indexWhere((share) => share > 0.005) - 1);
  // Against the end and not against the frame before: what comes to rest
  // slowly, or a small thing that jumps at the end, changes little each time.
  final to = min(
    frames.length,
    frames.lastIndexWhere((each) => each.differs(frames.last) > 0.001) + 2,
  );
  if (to <= from + 1) fail('nothing moves in «$name»');
  String when(int i) => '${(i - from) * apart} ms';
  for (var i = from; i < to; i++) {
    if (!flashes(i)) continue;
    File('$_folder/flashes.txt').writeAsStringSync(
      '«$name» at ${when(i)}: ${(alone[i] * 100).round()}% of the screen is '
      'like that for one frame alone\n',
      mode: FileMode.append,
    );
  }
  const perRow = 12;
  const rows = 3;
  const gap = 6.0;
  const label = 18.0;
  final size = Size(_Frame.width, frames.first.image.height.toDouble());
  for (var start = from, page = 1; start < to; start += perRow * rows, page++) {
    final shown = min(perRow * rows, to - start);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFF777777), BlendMode.src);
    for (var i = 0; i < shown; i++) {
      final at = start + i;
      final corner = Offset(
        gap + (i % perRow) * (size.width + gap),
        gap + (i ~/ perRow) * (size.height + label + gap),
      );
      _label(
        canvas,
        '${when(at)}  ${(change[at] * 100).round()}%',
        corner,
        flashes(at) ? const Color(0xFFFF2010) : const Color(0xFFFFFFFF),
        12,
      );
      canvas.drawImage(
        frames[at].image,
        corner + const Offset(0, label),
        Paint(),
      );
    }
    await _write(
      'film-$name-$page',
      await recorder.endRecording().toImage(
        (gap + perRow * (size.width + gap)).round(),
        (gap + (shown / perRow).ceil() * (size.height + label + gap)).round(),
      ),
    );
  }
}
