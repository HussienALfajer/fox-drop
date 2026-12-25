import 'package:customer/src/fox/fox_motion.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final acts = {
    for (final scene in FoxScene.values)
      for (final entrance in FoxEntrance.values)
        '${scene.name}, ${entrance.name}': FoxAct.arrive(scene, entrance),
    'ready': FoxAct.of(FoxMove.ready),
    'refused': FoxAct.of(FoxMove.shake),
  };

  test('every movement takes under two seconds', () {
    for (final MapEntry(key: name, value: act) in acts.entries) {
      expect(act.length, inInclusiveRange(1, 1999), reason: name);
    }
  });

  test('every movement ends at rest, with all he holds in place', () {
    for (final MapEntry(key: name, value: act) in acts.entries) {
      final pose = act.pose(act.length);
      expect(pose.dx, closeTo(0, 0.005), reason: name);
      expect(pose.dy, closeTo(0, 0.005), reason: name);
      expect(pose.scale, closeTo(1, 0.005), reason: name);
      expect(pose.turn, closeTo(0, 0.005), reason: name);
      expect(act.held(act.length), greaterThan(0), reason: name);
    }
  });

  test('he moves as one piece and only a little', () {
    for (final scene in FoxScene.values) {
      final act = FoxAct.arrive(scene, FoxEntrance.inPlace);
      for (var ms = 0.0; ms <= act.length; ms += 10) {
        final pose = act.pose(ms);
        expect(pose.dx.abs(), lessThan(0.03), reason: scene.name);
        expect(pose.dy.abs(), lessThan(0.04), reason: scene.name);
        expect(pose.scale, inInclusiveRange(0.95, 1.1), reason: scene.name);
        expect(pose.turn.abs(), lessThan(3), reason: scene.name);
      }
    }
  });

  test('a new scene rises from below, after the old one has left', () {
    final act = FoxAct.arrive(FoxScene.offline, FoxEntrance.change);
    expect(act.pose(0).dy, greaterThan(1));
    expect(act.leaving(0), 0);
    expect(act.leaving(FoxAct.leave), greaterThan(1));
  });

  test('he changes in place only between drawings that stand alike', () {
    bool alike(FoxScene a, FoxScene b) => a.standsLike(b) && b.standsLike(a);
    expect(alike(FoxScene.numberAsk, FoxScene.numberShort), isTrue);
    expect(alike(FoxScene.codeSent, FoxScene.codeWrong), isTrue);
    expect(alike(FoxScene.numberAsk, FoxScene.offline), isFalse);
    expect(alike(FoxScene.numberAsk, FoxScene.codeSent), isFalse);
  });
}
