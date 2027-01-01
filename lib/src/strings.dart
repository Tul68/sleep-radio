/// Simple two-language strings chosen from GIZLET_LANG.
class L10n {
  const L10n(this.zh);

  factory L10n.fromLanguage(String? language) =>
      L10n((language ?? 'zh-CN').toLowerCase().startsWith('zh'));

  final bool zh;

  String get appName => zh ? '睡眠电台' : 'Sleep Radio';
  String get tagline => zh ? '助眠 · 网络收音机' : 'Sleep · Internet Radio';

  String get tabRelax => zh ? '助眠' : 'Relax';
  String get tabRegular => zh ? '常规电台' : 'Stations';
  String get tabAdd => zh ? '添加电台' : 'Add station';

  String get nowPlaying => zh ? '正在播放' : 'NOW PLAYING';
  String get paused => zh ? '已暂停' : 'Paused';
  String get connecting => zh ? '连接中…' : 'Connecting…';
  String get idle => zh ? '选择电台开始收听' : 'Pick a station to listen';
  String get errorPrefix => zh ? '播放失败' : 'Playback failed';
  String get retry => zh ? '重试' : 'Retry';

  String get timerTitle => zh ? '定时关闭' : 'Sleep timer';
  String get timerOff => zh ? '关闭' : 'Off';
  String get timerMinutes => zh ? '分钟' : 'min';
  String get timerActive => zh ? '剩余' : 'Left';
  String get timerHint => zh ? '定时结束后淡出并停止' : 'Fades out and stops when time is up';
  String get timerDone => zh ? '定时结束，晚安' : 'Timer finished · good night';

  String get volume => zh ? '音量' : 'Volume';
  String get muted => zh ? '已静音' : 'Muted';

  String get addTitle => zh ? '添加自定义电台' : 'Add custom station';
  String get nameLabel => zh ? '名称' : 'Name';
  String get urlLabel => zh ? '流地址' : 'Stream URL';
  String get namePlaceholder => zh ? '例如：深夜爵士' : 'e.g. Late Night Jazz';
  String get urlPlaceholder => zh ? 'https://example.com/stream.mp3' : 'https://example.com/stream.mp3';
  String get save => zh ? '保存并播放' : 'Save & play';
  String get cancel => zh ? '取消' : 'Cancel';
  String get delete => zh ? '删除' : 'Delete';
  String get addStation => zh ? '添加自定义电台…' : 'Add custom station…';
  String get invalidUrl =>
      zh ? '请输入 http:// 或 https:// 开头的网址' : 'Enter an http:// or https:// URL';
  String get emptyName => zh ? '请填写电台名称' : 'Enter a station name';
  String get customGroup => zh ? '自定义' : 'Custom';
  String get deleteConfirm =>
      zh ? '按 A 确认删除，按 B 取消' : 'A to delete, B to cancel';
  String get deleted => zh ? '已删除电台' : 'Station deleted';
  String get saved => zh ? '已保存电台' : 'Station saved';
  String get offlineHint =>
      zh ? '网络不可用或电台暂时无法连接' : 'Network unavailable or stream offline';
  String get backspace => zh ? '退格' : 'Del';
  String get space => zh ? '空格' : 'Space';
  String get done => zh ? '完成' : 'Done';

  String timerChoice(int minutes) =>
      minutes == 0 ? timerOff : '$minutes $timerMinutes';

  String countdown(Duration remaining) {
    final total = remaining.inSeconds.clamp(0, 5999);
    final h = total ~/ 3600;
    final m = (total ~/ 60) % 60;
    final s = total % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get hintBar => zh
      ? '十字键 选台 · A 播放 · X 定时 · L/R 分类 · Start 添加'
      : 'D-pad select · A play · X timer · L/R tabs · Start add';
  String get editorBackHint => zh ? 'B 返回 · A 确认' : 'B back · A confirm';
}
