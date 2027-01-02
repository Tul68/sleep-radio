import 'strings.dart';

enum StationGroup { relax, regular }

extension StationGroupLabel on StationGroup {
  String label(L10n l10n) =>
      this == StationGroup.relax ? l10n.tabRelax : l10n.tabRegular;
}

/// A public internet radio stream, or one added by the user.
class Station {
  const Station({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.subtitleZh,
    required this.subtitleEn,
    required this.url,
    required this.group,
    this.custom = false,
    this.urls = const <String>[],
  });

  final String id;
  final String nameZh;
  final String nameEn;
  final String subtitleZh;
  final String subtitleEn;
  final String url;
  final StationGroup group;
  final bool custom;

  /// Extra stream candidates (mirrors or lower bitrates) from the directory
  /// or a user backup. Kept const-friendly so `builtins` stays a const list.
  final List<String> urls;

  /// Ordered candidates: the primary [url] first, then unique valid extras.
  /// Tried in order when a line fails to start or drops mid-play.
  List<String> get candidates => urls.isEmpty
      ? <String>[url]
      : <String>[
          url,
          ...urls.where(
            (u) => u != url && StationCatalog.validateUrl(u) != null,
          ),
        ];

  String name(L10n l10n) => l10n.zh ? nameZh : nameEn;
  String subtitle(L10n l10n) => l10n.zh ? subtitleZh : subtitleEn;

  /// Two-letter badge shown in the station row.
  String badge(L10n l10n) {
    final text = name(l10n).trim();
    if (text.isEmpty) return '?';
    if (l10n.zh) return text.substring(0, 1);
    final words = text.split(RegExp(r'\s+'));
    if (words.length > 1) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return text.substring(0, text.length < 2 ? 1 : 2).toUpperCase();
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'nameZh': nameZh,
        'nameEn': nameEn,
        'subtitleZh': subtitleZh,
        'subtitleEn': subtitleEn,
        'url': url,
        'group': group.name,
        if (urls.isNotEmpty) 'urls': urls,
      };

  factory Station.fromJson(Map<String, Object?> json) {
    final name = (json['nameZh'] as String? ?? '').trim();
    final primary = json['url'] as String? ?? '';
    final extras = (json['urls'] as List? ?? const [])
        .whereType<String>()
        .where((u) => u != primary && StationCatalog.validateUrl(u) != null)
        .toList();
    return Station(
      id: json['id'] as String? ?? 'custom-${name.hashCode}',
      nameZh: name.isEmpty ? (json['nameEn'] as String? ?? 'Station') : name,
      nameEn: (json['nameEn'] as String? ?? json['nameZh'] as String? ?? 'Station'),
      subtitleZh: json['subtitleZh'] as String? ?? '',
      subtitleEn: json['subtitleEn'] as String? ?? '',
      url: primary,
      group: json['group'] == 'regular'
          ? StationGroup.regular
          : StationGroup.relax,
      custom: true,
      urls: extras,
    );
  }
}

/// Public, listener-supported streams verified on 2026-01-01.
/// Audio credits and stream terms are recorded in ASSETS.md.
class StationCatalog {
  StationCatalog._();

  static const builtins = <Station>[
    // 助眠 / Relax
    Station(
      id: 'somafm-dronezone',
      nameZh: '无人机音景',
      nameEn: 'Drone Zone',
      subtitleZh: 'SomaFM · 舒缓长音氛围',
      subtitleEn: 'SomaFM · Ambient textures',
      url: 'https://ice4.somafm.com/dronezone-128-mp3',
      group: StationGroup.relax,
    ),
    Station(
      id: 'somafm-dz2',
      nameZh: '深层无人机音景',
      nameEn: 'Drone Zone 2',
      subtitleZh: 'SomaFM · 更深沉的无节拍音景',
      subtitleEn: 'SomaFM · Darker ambient drones',
      url: 'https://ice4.somafm.com/dz2-128-mp3',
      group: StationGroup.relax,
    ),
    Station(
      id: 'somafm-deepspaceone',
      nameZh: '深空一号',
      nameEn: 'Deep Space One',
      subtitleZh: 'SomaFM · 太空漂浮氛围',
      subtitleEn: 'SomaFM · Floating space music',
      url: 'https://ice4.somafm.com/deepspaceone-128-mp3',
      group: StationGroup.relax,
    ),
    Station(
      id: 'somafm-groovesalad',
      nameZh: '律动沙拉',
      nameEn: 'Groove Salad',
      subtitleZh: 'SomaFM · 慢拍 downtempo',
      subtitleEn: 'SomaFM · Chilled downtempo',
      url: 'https://ice2.somafm.com/groovesalad-128-mp3',
      group: StationGroup.relax,
    ),
    Station(
      id: 'somafm-lush',
      nameZh: '柔光',
      nameEn: 'Lush',
      subtitleZh: 'SomaFM · 柔和女声电子',
      subtitleEn: 'SomaFM · Mellow female vocals',
      url: 'https://ice4.somafm.com/lush-128-mp3',
      group: StationGroup.relax,
    ),
    Station(
      id: 'rp-mellow',
      nameZh: '天堂电台 · 轻柔',
      nameEn: 'Radio Paradise Mellow',
      subtitleZh: '听众赞助 · 轻柔慢调',
      subtitleEn: 'Listener-supported · Mellow mix',
      url: 'https://stream.radioparadise.com/mellow-128',
      group: StationGroup.relax,
    ),

    // 常规电台 / Regular
    Station(
      id: 'somafm-secretagent',
      nameZh: '秘密特工',
      nameEn: 'Secret Agent',
      subtitleZh: 'SomaFM · 爵士与休闲 lounge',
      subtitleEn: 'SomaFM · Spy jazz & lounge',
      url: 'https://ice4.somafm.com/secretagent-128-mp3',
      group: StationGroup.regular,
    ),
    Station(
      id: 'somafm-bossa',
      nameZh: '巴萨之外',
      nameEn: 'Bossa Beyond',
      subtitleZh: 'SomaFM · 巴萨诺瓦与世界音乐',
      subtitleEn: 'SomaFM · Bossa nova & world',
      url: 'https://ice4.somafm.com/bossa-128-mp3',
      group: StationGroup.regular,
    ),
    Station(
      id: 'somafm-illstreet',
      nameZh: '伊利诺伊休息室',
      nameEn: 'Illinois Street Lounge',
      subtitleZh: 'SomaFM · 复古休闲节拍',
      subtitleEn: 'SomaFM · Classic lounge',
      url: 'https://ice4.somafm.com/illstreet-128-mp3',
      group: StationGroup.regular,
    ),
    Station(
      id: 'somafm-folkfwd',
      nameZh: '民谣向前',
      nameEn: 'Folk Forward',
      subtitleZh: 'SomaFM · 独立民谣',
      subtitleEn: 'SomaFM · Indie folk',
      url: 'https://ice4.somafm.com/folkfwd-128-mp3',
      group: StationGroup.regular,
    ),
    Station(
      id: 'somafm-beatblender',
      nameZh: '节拍搅拌机',
      nameEn: 'Beat Blender',
      subtitleZh: 'SomaFM · 轻电子律动',
      subtitleEn: 'SomaFM · Downtempo beats',
      url: 'https://ice4.somafm.com/beatblender-128-mp3',
      group: StationGroup.regular,
    ),
    Station(
      id: 'rp-main',
      nameZh: '天堂电台 · 精选',
      nameEn: 'Radio Paradise Main',
      subtitleZh: '听众赞助 · 混合精选',
      subtitleEn: 'Listener-supported · Main mix',
      url: 'https://stream.radioparadise.com/aac-128',
      group: StationGroup.regular,
    ),
  ];

  static List<Station> forGroup(StationGroup group, List<Station> custom) => [
        ...builtins.where((s) => s.group == group),
        ...custom.where((s) => s.group == group),
      ];

  static Station? byId(String id, List<Station> custom) {
    for (final s in builtins) {
      if (s.id == id) return s;
    }
    for (final s in custom) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Accepts http(s) URLs with a host; trims surrounding whitespace.
  static String? validateUrl(String raw) {
    final trimmed = raw.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static Station customStation({
    required String name,
    required String url,
    required StationGroup group,
    int sequence = 0,
  }) {
    final cleanName = name.trim();
    final cleanUrl = validateUrl(url)!;
    return Station(
      id: 'user-${DateTime.now().microsecondsSinceEpoch}-$sequence',
      nameZh: cleanName,
      nameEn: cleanName,
      subtitleZh: '自定义 · ${uriHost(cleanUrl)}',
      subtitleEn: 'Custom · ${uriHost(cleanUrl)}',
      url: cleanUrl,
      group: group,
      custom: true,
    );
  }

  static String uriHost(String url) => Uri.tryParse(url)?.host ?? url;
}
