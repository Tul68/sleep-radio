/// Pure sleep-timer state; takes the current time so tests are deterministic.
enum SleepTimerOption {
  off(0),
  minutes15(15),
  minutes30(30),
  minutes45(45),
  minutes60(60),
  minutes90(90);

  const SleepTimerOption(this.minutes);
  final int minutes;
}

class SleepTimer {
  SleepTimer({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  SleepTimerOption _option = SleepTimerOption.off;
  DateTime? _endsAt;

  SleepTimerOption get option => _option;
  DateTime? get endsAt => _endsAt;

  bool get isActive => _option != SleepTimerOption.off && _endsAt != null;

  void start(SleepTimerOption option) {
    _option = option;
    _endsAt = option == SleepTimerOption.off
        ? null
        : _now().add(Duration(minutes: option.minutes));
  }

  void cancel() {
    _option = SleepTimerOption.off;
    _endsAt = null;
  }

  /// Returns null when inactive, otherwise the clamped remaining duration.
  Duration? remaining({DateTime? at}) {
    final end = _endsAt;
    if (end == null) return null;
    final diff = end.difference(at ?? _now()).inSeconds;
    return Duration(seconds: diff < 0 ? 0 : diff);
  }

  bool isExpired({DateTime? at}) {
    final left = remaining(at: at);
    return left != null && left.inSeconds == 0;
  }
}
