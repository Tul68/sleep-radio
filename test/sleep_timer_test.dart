import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/sleep_timer.dart';
import 'package:sleep_radio/src/strings.dart';

void main() {
  test('starts with an exact deadline and counts down to zero', () {
    var now = DateTime.utc(2026, 1, 1, 22, 0);
    final timer = SleepTimer(now: () => now);
    expect(timer.isActive, isFalse);
    expect(timer.remaining(), isNull);

    timer.start(SleepTimerOption.minutes30);
    expect(timer.isActive, isTrue);
    expect(timer.remaining(), const Duration(minutes: 30));
    expect(timer.isExpired(), isFalse);

    now = now.add(const Duration(minutes: 29, seconds: 41));
    expect(timer.remaining(), const Duration(seconds: 19));
    expect(const L10n(true).countdown(timer.remaining()!), '00:19');

    now = now.add(const Duration(seconds: 19));
    expect(timer.remaining(), Duration.zero);
    expect(timer.isExpired(), isTrue);

    now = now.add(const Duration(minutes: 5));
    expect(timer.remaining(), Duration.zero);
  });

  test('off and cancel clear the deadline', () {
    var now = DateTime.utc(2026, 1, 1, 22, 0);
    final timer = SleepTimer(now: () => now);
    timer.start(SleepTimerOption.minutes15);
    timer.cancel();
    expect(timer.isActive, isFalse);
    expect(timer.remaining(), isNull);
    expect(timer.isExpired(), isFalse);

    timer.start(SleepTimerOption.off);
    expect(timer.option, SleepTimerOption.off);
    expect(timer.endsAt, isNull);
  });
}
