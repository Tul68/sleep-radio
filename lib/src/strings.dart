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
  String get tabFavorites => zh ? '收藏' : 'Favorites';
  String get tabRecent => zh ? '最近' : 'Recent';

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
  String get timerCustom => zh ? '自定义分钟' : 'Custom minutes';
  String get timerSnooze => zh ? '再睡 10 分钟' : 'Snooze 10 min';
  String get timerFade => zh ? '淡出时长' : 'Fade-out';
  String get timerSeconds => zh ? '秒' : 's';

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
  String get on => zh ? '开' : 'On';
  String get off => zh ? '关' : 'Off';

  // Directory search
  String get searchTitle => zh ? '搜索电台目录' : 'Search radio directory';
  String get searchKeyword => zh ? '关键词' : 'Keyword';
  String get searchPlaceholder =>
      zh ? '输入英文 / 拼音，如 ambient' : 'Type English / pinyin, e.g. ambient';
  String get searchEmpty => zh ? '没有匹配的电台' : 'No matching stations';
  String get searchAdded => zh ? '已添加' : 'Added';
  String get searchAdd => zh ? '添加并播放' : 'Add & play';
  String get searchAll => zh ? '全部标签' : 'All tags';
  String get searchGroup => zh ? '归入' : 'Add to';
  String get searchFilter => zh ? '仅本类' : 'This group';
  String get searchResults => zh ? '个结果' : 'results';
  String get searchHint =>
      zh ? 'Select 切换区域 · L/R 标签 · X 清空 · Y 归类 · Start 筛选 · B 返回'
         : 'Select switch area · L/R tags · X clear · Y group · Start filter · B back';
  String get searchTyping => zh ? '键盘输入' : 'Typing';
  String get searchBrowsing => zh ? '结果列表' : 'Results';
  String get searchFromDirectory =>
      zh ? '从目录搜索添加…' : 'Search the directory…';
  String get searchCount(int count) =>
      zh ? '目录 $count 个电台' : '$count stations in directory';

  // Favorites and recent
  String get favoriteOn => zh ? '已收藏' : 'Favorited';
  String get favoriteOff => zh ? '取消收藏' : 'Unfavorited';
  String get emptyFavorites =>
      zh ? '还没有收藏，选中电台按 Y 之外的收藏键…' : 'No favorites yet';
  String get emptyRecent => zh ? '还没有收听记录' : 'No recent stations';
  String get recentTitle => zh ? '最近播放' : 'Recently played';

  // Settings and diagnostics
  String get settingsTitle => zh ? '设置与诊断' : 'Settings & diagnostics';
  String get settingsFade => zh ? '定时淡出' : 'Timer fade-out';
  String get settingsResume =>
      zh ? '启动时恢复上次电台' : 'Resume last station on start';
  String get settingsLanguage => zh ? '界面语言' : 'Language';
  String get settingsLanguageAuto => zh ? '跟随系统' : 'Follow system';
  String get settingsHint =>
      zh ? 'L/R 调音量 · X 淡出时长 · Y 恢复播放 · Start 语言 · B 返回'
         : 'L/R volume · X fade · Y resume · Start language · B back';
  String get diagTitle => zh ? '诊断信息' : 'Diagnostics';
  String get diagStatus => zh ? '播放状态' : 'Playback status';
  String get diagUrl => zh ? '当前流' : 'Current stream';
  String get diagError => zh ? '错误' : 'Error';
  String get diagCustom => zh ? '自定义电台' : 'Custom stations';
  String get diagDirectory => zh ? '目录电台' : 'Directory stations';
  String get diagLast => zh ? '上次收听' : 'Last played';
  String get diagNone => zh ? '无' : 'none';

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
      ? '十字键 选台 · A 播放 · X 定时 · Y 收藏 · L/R 分类 · Start 搜索 · Select 静音 · B 停止'
      : 'D-pad select · A play · X timer · Y favorite · L/R tabs · Start search · Select mute · B stop';
  String get hintBarShort => zh
      ? 'A 播放 · X 定时 · Start 搜索 · Select 静音 · B 停止'
      : 'A play · X timer · Start search · Select mute · B stop';
  String get editorBackHint => zh ? 'B 返回 · A 确认' : 'B back · A confirm';
}
