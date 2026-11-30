import 'package:cdtp_app/domain/camera/frame_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime t0 = DateTime(2026, 11, 30, 12);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('frames get their time relative to the test start', () {
    final FrameLog log = FrameLog(testStartedAt: t0);
    expect(log.frame(at(40)), const Duration(milliseconds: 40));
    expect(log.frame(at(107)), const Duration(milliseconds: 107));
    expect(log.firstFrameAt, const Duration(milliseconds: 40));
    expect(log.lastFrameAt, const Duration(milliseconds: 107));
    expect(log.frameCount, 2);
  });

  test('frames before the start count as time zero', () {
    final FrameLog log = FrameLog(testStartedAt: t0);
    expect(log.frame(t0.subtract(const Duration(milliseconds: 5))),
        Duration.zero);
  });

  test('video offset: only the first start counts', () {
    final FrameLog log = FrameLog(testStartedAt: t0);
    expect(log.videoOffset, isNull);
    log.videoStarted(at(180));
    log.videoStarted(at(900));
    expect(log.videoOffset, const Duration(milliseconds: 180));
  });

  test('30 fps gives about 30 fps, recent and average', () {
    final FrameLog log = FrameLog(testStartedAt: t0);
    for (int i = 0; i <= 90; i++) {
      log.frame(at((i * 1000 / 30).round()));
    }
    expect(log.averageFps, closeTo(30, 0.2));
    expect(log.recentFps, closeTo(30, 0.5));
    expect(log.gapCount, 0);
  });

  test('gaps longer than the warning are counted', () {
    final FrameLog log = FrameLog(
        testStartedAt: t0, gapWarning: const Duration(milliseconds: 200));
    log.frame(at(0));
    log.frame(at(66));
    log.frame(at(266)); // 200 ms: not longer than the warning
    log.frame(at(600)); // 334 ms
    log.frame(at(1100)); // 500 ms
    expect(log.gapCount, 2);
    expect(log.longestGap, const Duration(milliseconds: 500));
  });

  test('recent fps uses only the window', () {
    final FrameLog log = FrameLog(
        testStartedAt: t0, fpsWindow: const Duration(seconds: 1));
    for (int i = 0; i <= 30; i++) {
      log.frame(at(i * 100)); // 10 fps for 3 s
    }
    for (int i = 1; i <= 20; i++) {
      log.frame(at(3000 + i * 50)); // then 20 fps for 1 s
    }
    expect(log.recentFps, closeTo(20, 0.5));
  });

  test('no rate before two frames', () {
    final FrameLog log = FrameLog(testStartedAt: t0);
    expect(log.recentFps, isNull);
    expect(log.averageFps, isNull);
    log.frame(at(10));
    expect(log.recentFps, isNull);
    expect(log.averageFps, isNull);
  });
}
