import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';

import '../backup.dart';
import '../radio_controller.dart';
import '../radio_directory.dart';
import '../search_controller.dart';
import '../shared_dir.dart';
import '../sleep_timer.dart';
import '../spectrum_source.dart';
import '../stations.dart';
import '../strings.dart';
import 'menu_sheet.dart';
import 'presets_sheet.dart';
import 'search_sheet.dart';
import 'settings_sheet.dart';
import 'station_editor.dart';
import 'theme.dart';
import 'timer_sheet.dart';
import 'visualizer.dart';

enum OverlayMode {
  none,
  timer,
  editor,
  deleteConfirm,
  search,
  settings,
  menu,
  presets,
}

/// Which station list is shown. L/R cycles through these.
enum ViewMode { relax, regular, favorites, recent }

/// The single controller-driven screen: station views, a focusable station
/// list, the sleep timer, the directory search and the now-playing bar.
class SleepRadioShell extends StatefulWidget {
  const SleepRadioShell({
    super.key,
    required this.player,
    required this.library,
    required this.timer,
    required this.l10n,
    required this.clock,
    required this.directory,
    required this.search,
    this.languageLabel = '',
    this.onLanguageChange,
    this.initialGroup = StationGroup.relax,
    this.initialOverlay = OverlayMode.none,
    this.initialCountdown,
    this.onExit,
    this.backup,
    this.animateVisualizer = true,
    this.visualizerTick = 0,
  });

  final RadioController player;
  final RadioLibrary library;
  final SleepTimer timer;
  final L10n l10n;
  final DateTime Function() clock;
  final RadioDirectory directory;
  final StationSearchController search;
  final String languageLabel;
  final ValueChanged<String?>? onLanguageChange;
  final StationGroup initialGroup;
  final OverlayMode initialOverlay;
  final Duration? initialCountdown;
  final VoidCallback? onExit;
  final BackupService? backup;
  final bool animateVisualizer;
  final int visualizerTick;

  @override
  State<SleepRadioShell> createState() => _SleepRadioShellState();
}

class _SleepRadioShellState extends State<SleepRadioShell> {
  late ViewMode view;
  late OverlayMode overlay;
  Station? deleting;
  String? focusedStationId;
  int? focusedPreset;
  String? toast;
  Timer? ticker;
  Timer? toastTimer;
  Duration? frozenCountdown;

  late final BackupService backup;
  late final SpectrumSource spectrumSource = const ProceduralSpectrumSource();

  RadioController get player => widget.player;
  RadioLibrary get library => widget.library;
  SleepTimer get timer => widget.timer;
  L10n get l10n => widget.l10n;

  @override
  void initState() {
    super.initState();
    view = widget.initialGroup == StationGroup.regular
        ? ViewMode.regular
        : ViewMode.relax;
    overlay = widget.initialOverlay;
    frozenCountdown = widget.initialCountdown;
    backup = widget.backup ?? BackupService(library, createSharedFiles());
    player.addListener(_onPlayerChanged);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    player.removeListener(_onPlayerChanged);
    ticker?.cancel();
    toastTimer?.cancel();
    spectrumSource.dispose();
    super.dispose();
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  void _tick() {
    if (!mounted) return;
    setState(() {});
    if (timer.isExpired(at: widget.clock()) && player.isActive) {
      timer.cancel();
      unawaited(player.fadeOutAndStop());
      _showToast(l10n.timerDone);
    }
  }

  void _showToast(String message) {
    toastTimer?.cancel();
    setState(() => toast = message);
    toastTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => toast = null);
    });
  }

  List<Station> get visibleStations => switch (view) {
        ViewMode.relax => library.stations(StationGroup.relax),
        ViewMode.regular => library.stations(StationGroup.regular),
        ViewMode.favorites => library.favoriteStations(),
        ViewMode.recent => library.recentStations(),
      };

  String get emptyLabel => switch (view) {
        ViewMode.favorites => l10n.emptyFavorites,
        ViewMode.recent => l10n.emptyRecent,
        _ => l10n.idle,
      };

  void _selectView(ViewMode next) {
    if (view == next) return;
    setState(() {
      view = next;
      focusedStationId = null;
    });
  }

  void _cycleView(int direction) {
    final values = ViewMode.values;
    final index = values.indexOf(view);
    _selectView(values[(index + direction + values.length) % values.length]);
  }

  Future<void> _play(Station station) async {
    if (player.current?.id == station.id && player.isActive) {
      await player.stop(clearCurrent: false);
    } else {
      await player.tune(station);
    }
  }

  void _openTimer() {
    frozenCountdown = null;
    setState(() => overlay = OverlayMode.timer);
  }

  void _chooseTimer(SleepTimerOption option) {
    timer.start(option);
    frozenCountdown = null;
    setState(() => overlay = OverlayMode.none);
    _showToast(l10n.timerChoice(option.minutes));
  }

  void _chooseCustom(int minutes) {
    timer.startCustom(minutes);
    frozenCountdown = null;
    setState(() => overlay = OverlayMode.none);
    _showToast(l10n.timerChoice(minutes));
  }

  void _closeOverlay() {
    setState(() {
      overlay = OverlayMode.none;
      deleting = null;
    });
  }

  void _openEditor() {
    setState(() => overlay = OverlayMode.editor);
  }

  void _openSearch() {
    setState(() => overlay = OverlayMode.search);
    widget.search.open();
  }

  void _openSettings() {
    setState(() => overlay = OverlayMode.settings);
  }

  void _openMenu() {
    setState(() => overlay = OverlayMode.menu);
  }

  void _openPresets() {
    focusedPreset = 0;
    setState(() => overlay = OverlayMode.presets);
  }

  void _cycleTheme() {
    final current = library.settings.theme;
    final index = palettes.indexWhere((p) => p.id == current);
    final next = palettes[(index + 1) % palettes.length];
    unawaited(library.updateSettings(library.settings.copyWith(theme: next.id)));
    _showToast(l10n.themeName(next.id));
  }

  /// Off -> bars -> aura -> orbit -> off. Turning it off removes the layer
  /// and stops its ticker, so the visualizer costs nothing when disabled.
  void _cycleVisualizer() {
    final next = nextVisualizerStyle(visualizerStyle(library.settings.visualizer));
    unawaited(library.updateSettings(
      library.settings.copyWith(visualizer: next.name),
    ));
    _showToast(l10n.vizName(next.name));
  }

  Future<void> _exportBackup() async {
    await backup.exportBackup();
    _showToast(l10n.backupExported);
  }

  Future<void> _importBackup() async {
    final count = await backup.importBackup();
    _showToast(count < 0 ? l10n.backupFailed : l10n.backupImported(count));
  }

  Future<void> _importM3u() async {
    final count = await backup.importPlaylists();
    _showToast(count < 0
        ? l10n.m3uEmpty
        : l10n.m3uImported(count));
  }

  Future<void> _playPreset(int index) async {
    final id = index < library.presets.length ? library.presets[index] : null;
    final station = id == null ? null : library.stationById(id);
    if (station == null) {
      _showToast(l10n.presetsEmpty);
      return;
    }
    setState(() => overlay = OverlayMode.none);
    await _play(station);
  }

  Future<void> _storePreset() async {
    final index = focusedPreset;
    final station = player.current;
    if (index == null || station == null) return;
    await library.setPreset(index, station.id);
    _showToast(l10n.presetsSaved);
  }

  Future<void> _clearPreset() async {
    final index = focusedPreset;
    if (index == null) return;
    await library.setPreset(index, null);
    _showToast(l10n.presetsCleared);
  }

  List<MenuAction> get _menuActions => [
        MenuAction(l10n.menuSearch, _openSearch),
        MenuAction(l10n.menuEditor, _openEditor),
        MenuAction(l10n.menuPresets, _openPresets),
        MenuAction(l10n.menuSettings, _openSettings),
        MenuAction(l10n.menuTheme, _cycleTheme),
        MenuAction(l10n.menuVisualizer, _cycleVisualizer),
        MenuAction(l10n.menuExport, () => unawaited(_exportBackup())),
        MenuAction(l10n.menuImport, () => unawaited(_importBackup())),
        MenuAction(l10n.menuM3u, () => unawaited(_importM3u())),
      ];

  Future<void> _saveStation(Station station) async {
    await library.add(station);
    setState(() {
      view = station.group == StationGroup.relax
          ? ViewMode.relax
          : ViewMode.regular;
      overlay = OverlayMode.none;
    });
    _showToast(l10n.saved);
    await _play(station);
  }

  Future<void> _addFromDirectory(DirectoryEntry entry) async {
    final existing = library.stationById(entry.id);
    final station = existing ?? entry.toStation(widget.search.addGroup);
    if (existing == null) await library.add(station);
    setState(() {
      view = station.group == StationGroup.relax
          ? ViewMode.relax
          : ViewMode.regular;
      overlay = OverlayMode.none;
    });
    _showToast(existing == null ? l10n.saved : l10n.searchAdded);
    await _play(station);
  }

  Future<void> _confirmDelete() async {
    final target = deleting;
    if (target == null) return;
    if (player.current?.id == target.id) {
      await player.stop();
    }
    await library.remove(target.id);
    setState(() {
      deleting = null;
      focusedStationId = null;
      overlay = OverlayMode.none;
    });
    _showToast(l10n.deleted);
  }

  void _settingsButton(GizletButton button) {
    switch (button) {
      case GizletButton.l1:
        unawaited(player.stepVolume(-0.1));
      case GizletButton.r1:
        unawaited(player.stepVolume(0.1));
      case GizletButton.x:
        final options = <int>[4, 6, 8, 12, 16];
        final index = options.indexOf(library.settings.fadeSeconds);
        final next = options[(index + 1) % options.length];
        unawaited(library.updateSettings(
          library.settings.copyWith(fadeSeconds: next),
        ));
        _showToast('${l10n.timerFade} $next ${l10n.timerSeconds}');
      case GizletButton.y:
        unawaited(library.updateSettings(
          library.settings.copyWith(resumeLast: !library.settings.resumeLast),
        ));
      case GizletButton.start:
        final options = <String?>['auto', 'zh-CN', 'en'];
        final current = library.settings.language ?? 'auto';
        final index = options.indexOf(current);
        final next = options[(index + 1) % options.length];
        widget.onLanguageChange?.call(next == 'auto' ? null : next);
      case GizletButton.select:
        _cycleVisualizer();
      default:
        break;
    }
  }

  /// Handles Gizlet buttons that are app-level commands. D-pad and A return
  /// null so GizletInputScope provides directional focus and activation.
  Object? _onButton(GizletButtonIntent intent) {
    final button = intent.button;
    if (overlay == OverlayMode.deleteConfirm) {
      if (button == GizletButton.a) {
        unawaited(_confirmDelete());
        return true;
      }
      if (button == GizletButton.b) {
        _closeOverlay();
        return true;
      }
      return null;
    }
    if (overlay == OverlayMode.timer) {
      if (button == GizletButton.b || button == GizletButton.x) {
        _closeOverlay();
        return true;
      }
      return null;
    }
    if (overlay == OverlayMode.editor) {
      if (button == GizletButton.b) {
        _closeOverlay();
        return true;
      }
      return null;
    }
    if (overlay == OverlayMode.search) {
      if (widget.search.onButton(button)) return true;
      if (button == GizletButton.b) {
        _closeOverlay();
        return true;
      }
      return null;
    }
    if (overlay == OverlayMode.settings) {
      if (button == GizletButton.b) {
        _closeOverlay();
        return true;
      }
      _settingsButton(button);
      return true;
    }
    if (overlay == OverlayMode.menu) {
      if (button == GizletButton.b) {
        _closeOverlay();
        return true;
      }
      return null;
    }
    if (overlay == OverlayMode.presets) {
      if (button == GizletButton.b) {
        _closeOverlay();
        return true;
      }
      if (button == GizletButton.y) {
        unawaited(_storePreset());
        return true;
      }
      if (button == GizletButton.x) {
        unawaited(_clearPreset());
        return true;
      }
      return null;
    }

    switch (button) {
      case GizletButton.l1:
        _cycleView(-1);
        return true;
      case GizletButton.r1:
        _cycleView(1);
        return true;
      case GizletButton.x:
        _openTimer();
        return true;
      case GizletButton.y:
        final focused = focusedStationId == null
            ? null
            : library.stationById(focusedStationId!);
        if (focused != null && focused.custom) {
          setState(() {
            deleting = focused;
            overlay = OverlayMode.deleteConfirm;
          });
        } else if (focused != null) {
          unawaited(library.toggleFavorite(focused.id));
          _showToast(library.favorites.contains(focused.id)
              ? l10n.favoriteOn
              : l10n.favoriteOff);
        }
        return true;
      case GizletButton.start:
        _openMenu();
        return true;
      case GizletButton.select:
        unawaited(player.toggleMute());
        return true;
      case GizletButton.b:
        if (player.isActive) {
          unawaited(player.stop());
          return true;
        }
        widget.onExit?.call();
        return true;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = LayoutMetrics(MediaQuery.sizeOf(context));
    final scale = metrics.scale;
    final stations = visibleStations;
    final countdown = frozenCountdown ?? timer.remaining(at: widget.clock());
    final current = player.current;
    final playingHere = current != null && player.isActive;

    return Actions(
      actions: {
        GizletButtonIntent: CallbackAction<GizletButtonIntent>(
          onInvoke: _onButton,
        ),
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([player, library]),
        builder: (context, _) => ColoredBox(
          color: nightColors.bg,
          child: DefaultTextStyle(
            style: TextStyle(
              fontFamily: appFontFamily,
              fontFamilyFallback: appFontFallback,
              color: nightColors.text,
            ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: SpectrumVisualizer(
                    source: spectrumSource,
                    style: visualizerStyle(library.settings.visualizer),
                    palette: activePalette,
                    active: playingHere,
                    seed: spectrumSeed(current?.id),
                    animate: widget.animateVisualizer,
                    initialTick: widget.visualizerTick,
                  ),
                ),
              ),
              Column(
                children: [
                  _Header(
                    l10n: l10n,
                    metrics: metrics,
                    view: view,
                    countdown: countdown,
                    onViewTap: _selectView,
                    onTimerTap: _openTimer,
                  ),
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey(view),
                      child: _StationList(
                        l10n: l10n,
                        metrics: metrics,
                        stations: stations,
                        emptyLabel: emptyLabel,
                        current: current,
                        playingHere: playingHere,
                        favorites: library.favorites,
                        showAddTiles: view == ViewMode.relax ||
                            view == ViewMode.regular,
                        onFocus: (focused, id) {
                          if (focused && mounted) {
                            setState(() => focusedStationId = id);
                          }
                        },
                        onTap: (station) => unawaited(_play(station)),
                        onDelete: (station) => setState(() {
                          deleting = station;
                          overlay = OverlayMode.deleteConfirm;
                        }),
                        onSearch: _openSearch,
                        onEditor: _openEditor,
                      ),
                    ),
                  ),
                  _NowPlayingBar(
                    l10n: l10n,
                    metrics: metrics,
                    player: player,
                    countdown: countdown,
                    onRetry: () => unawaited(player.retry()),
                    onStop: () => unawaited(player.stop(clearCurrent: false)),
                    onSettings: _openSettings,
                  ),
                ],
              ),
              if (toast != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 56 * scale,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14 * scale,
                          vertical: 6 * scale,
                        ),
                        decoration: BoxDecoration(
                          color: nightColors.surfaceRaised,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: nightColors.accent),
                        ),
                        child: Text(
                          toast!,
                          style: TextStyle(
                            fontSize: 12 * scale,
                            color: nightColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (overlay == OverlayMode.timer)
                TimerSheet(
                  l10n: l10n,
                  scale: scale,
                  selected: timer.option,
                  fadeSeconds: library.settings.fadeSeconds,
                  onSelect: _chooseTimer,
                  onCustom: _chooseCustom,
                  onClose: _closeOverlay,
                ),
              if (overlay == OverlayMode.editor)
                StationEditor(
                  l10n: l10n,
                  scale: scale,
                  onSave: (station) => unawaited(_saveStation(station)),
                  onCancel: _closeOverlay,
                ),
              if (overlay == OverlayMode.deleteConfirm)
                _DeleteConfirm(
                  l10n: l10n,
                  scale: scale,
                  name: deleting?.name(l10n) ?? '',
                  onConfirm: () => unawaited(_confirmDelete()),
                  onCancel: _closeOverlay,
                ),
              if (overlay == OverlayMode.search)
                SearchSheet(
                  controller: widget.search,
                  l10n: l10n,
                  scale: scale,
                  onAdd: (entry) => unawaited(_addFromDirectory(entry)),
                  onClose: _closeOverlay,
                  onManual: _openEditor,
                  onSettings: _openSettings,
                ),
              if (overlay == OverlayMode.settings)
                SettingsSheet(
                  player: player,
                  library: library,
                  directory: widget.directory,
                  l10n: l10n,
                  scale: scale,
                  languageLabel: widget.languageLabel,
                  spectrumSource: spectrumSource,
                  onClose: _closeOverlay,
                ),
              if (overlay == OverlayMode.menu)
                MenuSheet(
                  l10n: l10n,
                  scale: scale,
                  actions: _menuActions,
                ),
              if (overlay == OverlayMode.presets)
                PresetsSheet(
                  l10n: l10n,
                  scale: scale,
                  library: library,
                  onPlay: (index) => unawaited(_playPreset(index)),
                  onFocus: (index) {
                    if (mounted && focusedPreset != index) {
                      setState(() => focusedPreset = index);
                    }
                  },
                ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _StationList extends StatelessWidget {
  const _StationList({
    required this.l10n,
    required this.metrics,
    required this.stations,
    required this.emptyLabel,
    required this.current,
    required this.playingHere,
    required this.favorites,
    required this.showAddTiles,
    required this.onFocus,
    required this.onTap,
    required this.onDelete,
    required this.onSearch,
    required this.onEditor,
  });

  final L10n l10n;
  final LayoutMetrics metrics;
  final List<Station> stations;
  final String emptyLabel;
  final Station? current;
  final bool playingHere;
  final Set<String> favorites;
  final bool showAddTiles;
  final void Function(bool focused, String id) onFocus;
  final ValueChanged<Station> onTap;
  final ValueChanged<Station> onDelete;
  final VoidCallback onSearch;
  final VoidCallback onEditor;

  @override
  Widget build(BuildContext context) {
    final scale = metrics.scale;
    if (stations.isEmpty && !showAddTiles) {
      return Center(
        child: Text(
          emptyLabel,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12 * scale, color: nightColors.muted),
        ),
      );
    }
    final tileCount = stations.length + (showAddTiles ? 2 : 0);
    return FocusTraversalGroup(
      child: GridView.builder(
        padding: EdgeInsets.symmetric(
          horizontal: 12 * scale,
          vertical: 6 * scale,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: metrics.twoColumn ? 2 : 1,
          mainAxisExtent: 56 * scale,
          crossAxisSpacing: 6 * scale,
          mainAxisSpacing: 4 * scale,
        ),
        itemCount: tileCount,
        itemBuilder: (context, index) {
          if (index >= stations.length) {
            final isSearch = index == stations.length;
            return _AddTile(
              l10n: l10n,
              scale: scale,
              label: isSearch ? l10n.searchFromDirectory : l10n.addStation,
              icon: isSearch ? Icons.search : Icons.add_circle_outline,
              onTap: isSearch ? onSearch : onEditor,
            );
          }
          final station = stations[index];
          final active = current?.id == station.id && playingHere;
          return _StationTile(
            l10n: l10n,
            scale: scale,
            station: station,
            active: active,
            favorite: favorites.contains(station.id),
            autofocus: index == 0 && playingHere == false,
            onFocusChange: (focused) => onFocus(focused, station.id),
            onTap: () => onTap(station),
            onDelete: station.custom ? () => onDelete(station) : null,
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.l10n,
    required this.metrics,
    required this.view,
    required this.countdown,
    required this.onViewTap,
    required this.onTimerTap,
  });

  final L10n l10n;
  final LayoutMetrics metrics;
  final ViewMode view;
  final Duration? countdown;
  final ValueChanged<ViewMode> onViewTap;
  final VoidCallback onTimerTap;

  @override
  Widget build(BuildContext context) {
    final scale = metrics.scale;
    final title = Row(
      children: [
        Icon(Icons.nightlight_round,
            size: 22 * scale, color: nightColors.accent),
        SizedBox(width: 8 * scale),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17 * scale,
                  fontWeight: FontWeight.w800,
                  color: nightColors.text,
                ),
              ),
              Text(
                l10n.tagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10 * scale, color: nightColors.muted),
              ),
            ],
          ),
        ),
      ],
    );

    final chips = <Widget>[
      for (final mode in ViewMode.values) ...[
        _TabChip(
          label: _viewLabel(mode, l10n),
          icon: _viewIcon(mode),
          selected: view == mode,
          scale: scale,
          onTap: () => onViewTap(mode),
        ),
        SizedBox(width: 5 * scale),
      ],
      _TimerChip(
        l10n: l10n,
        scale: scale,
        countdown: countdown,
        onTap: onTimerTap,
      ),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        12 * scale,
        (metrics.shortScreen ? 6 : 10) * scale,
        12 * scale,
        7 * scale,
      ),
      decoration: BoxDecoration(
        color: nightColors.bgDeep,
        border: Border(bottom: BorderSide(color: nightColors.border)),
      ),
      child: FocusTraversalGroup(
        child: metrics.stackedHeader
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  title,
                  SizedBox(height: 6 * scale),
                  Row(children: chips),
                ],
              )
            : Row(children: [Expanded(child: title), ...chips]),
      ),
    );
  }

  static String _viewLabel(ViewMode mode, L10n l10n) => switch (mode) {
        ViewMode.relax => l10n.tabRelax,
        ViewMode.regular => l10n.tabRegular,
        ViewMode.favorites => l10n.tabFavorites,
        ViewMode.recent => l10n.tabRecent,
      };

  static IconData _viewIcon(ViewMode mode) => switch (mode) {
        ViewMode.relax => Icons.spa_outlined,
        ViewMode.regular => Icons.radio_outlined,
        ViewMode.favorites => Icons.favorite_border,
        ViewMode.recent => Icons.history,
      };
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.scale,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: selected || focused ? nightColors.focus : nightColors.surface,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 30 * scale,
                padding: EdgeInsets.symmetric(horizontal: 7 * scale),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: focused || selected
                        ? nightColors.accent
                        : nightColors.border,
                    width: focused ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 13 * scale, color: nightColors.cool),
                    SizedBox(width: 3 * scale),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11 * scale,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: nightColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({
    required this.l10n,
    required this.scale,
    required this.countdown,
    required this.onTap,
  });

  final L10n l10n;
  final double scale;
  final Duration? countdown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = countdown != null;
    return Focus(
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: active ? nightColors.surfaceRaised : nightColors.surface,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 30 * scale,
                padding: EdgeInsets.symmetric(horizontal: 7 * scale),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: focused || active
                        ? nightColors.accent
                        : nightColors.border,
                    width: focused ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 13 * scale, color: nightColors.accent),
                    SizedBox(width: 3 * scale),
                    Text(
                      active
                          ? '${l10n.timerActive} ${l10n.countdown(countdown!)}'
                          : l10n.timerTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11 * scale,
                        fontWeight: FontWeight.w700,
                        color: active ? nightColors.accent : nightColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StationTile extends StatelessWidget {
  const _StationTile({
    required this.l10n,
    required this.scale,
    required this.station,
    required this.active,
    required this.favorite,
    required this.autofocus,
    required this.onTap,
    this.onFocusChange,
    this.onDelete,
  });

  final L10n l10n;
  final double scale;
  final Station station;
  final bool active;
  final bool favorite;
  final bool autofocus;
  final VoidCallback onTap;
  final ValueChanged<bool>? onFocusChange;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: autofocus,
      onFocusChange: onFocusChange,
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: focused
                ? nightColors.focus
                : (active
                    ? nightColors.surfaceRaised
                    : nightColors.surface.withValues(alpha: 0.86)),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 50 * scale,
                padding: EdgeInsets.symmetric(horizontal: 10 * scale),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: focused
                        ? nightColors.accent
                        : (active ? nightColors.cool : nightColors.border),
                    width: focused ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32 * scale,
                      height: 32 * scale,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? nightColors.accent : nightColors.bgDeep,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        station.badge(l10n),
                        style: TextStyle(
                          fontSize: 13 * scale,
                          fontWeight: FontWeight.w800,
                          color: active ? nightColors.bgDeep : nightColors.cool,
                        ),
                      ),
                    ),
                    SizedBox(width: 10 * scale),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            station.name(l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14 * scale,
                              fontWeight: FontWeight.w700,
                              color: nightColors.text,
                            ),
                          ),
                          Text(
                            station.subtitle(l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10 * scale,
                              color: nightColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (favorite)
                      Icon(Icons.favorite,
                          size: 13 * scale, color: nightColors.error),
                    if (onDelete != null)
                      Icon(Icons.delete_outline,
                          size: 14 * scale, color: nightColors.muted),
                    if (active) ...[
                      SizedBox(width: 6 * scale),
                      Icon(Icons.graphic_eq,
                          size: 18 * scale, color: nightColors.accent),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({
    required this.l10n,
    required this.scale,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final L10n l10n;
  final double scale;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: focused ? nightColors.focus : nightColors.surface,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 40 * scale,
                padding: EdgeInsets.symmetric(horizontal: 12 * scale),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: focused ? nightColors.accent : nightColors.border,
                    width: focused ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 17 * scale, color: nightColors.accent),
                    SizedBox(width: 8 * scale),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12 * scale,
                          fontWeight: FontWeight.w600,
                          color: nightColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NowPlayingBar extends StatelessWidget {
  const _NowPlayingBar({
    required this.l10n,
    required this.metrics,
    required this.player,
    required this.countdown,
    required this.onRetry,
    required this.onStop,
    required this.onSettings,
  });

  final L10n l10n;
  final LayoutMetrics metrics;
  final RadioController player;
  final Duration? countdown;
  final VoidCallback onRetry;
  final VoidCallback onStop;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final scale = metrics.scale;
    final station = player.current;
    final statusText = switch (player.status) {
      PlaybackStatus.connecting => player.reconnecting
          ? l10n.reconnectingText(player.attempt)
          : (player.lineCount > 1
              ? l10n.connectingLine(player.lineIndex + 1, player.lineCount)
              : l10n.connecting),
      PlaybackStatus.playing => l10n.nowPlaying,
      PlaybackStatus.error =>
        '${l10n.errorPrefix}: ${player.error ?? l10n.offlineHint}',
      PlaybackStatus.idle => l10n.idle,
    };
    final statusColor = switch (player.status) {
      PlaybackStatus.playing => nightColors.ok,
      PlaybackStatus.error => nightColors.error,
      PlaybackStatus.connecting => nightColors.accent,
      PlaybackStatus.idle => nightColors.muted,
    };

    return Container(
      padding: EdgeInsets.fromLTRB(
        12 * scale,
        (metrics.shortScreen ? 5 : 8) * scale,
        12 * scale,
        6 * scale,
      ),
      decoration: BoxDecoration(
        color: nightColors.bgDeep,
        border: Border(top: BorderSide(color: nightColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                player.isPlaying ? Icons.volume_up : Icons.volume_off,
                size: 14 * scale,
                color: nightColors.muted,
              ),
              SizedBox(width: 4 * scale),
              SizedBox(
                width: 48 * scale,
                child: LinearProgressIndicator(
                  value: player.effectiveVolume,
                  minHeight: 4 * scale,
                  backgroundColor: nightColors.surface,
                  valueColor: AlwaysStoppedAnimation(nightColors.accent),
                ),
              ),
              SizedBox(width: 8 * scale),
              Expanded(
                child: Text(
                  station == null
                      ? statusText
                      : '${station.name(l10n)} · $statusText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11 * scale,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (player.status == PlaybackStatus.error)
                TextButton(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 6 * scale),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.retry, style: TextStyle(fontSize: 11 * scale)),
                ),
              if (player.isActive && countdown != null)
                Text(
                  l10n.countdown(countdown!),
                  style: TextStyle(
                    fontSize: 12 * scale,
                    fontWeight: FontWeight.w800,
                    color: nightColors.accent,
                  ),
                ),
              if (player.isActive)
                IconButton(
                  onPressed: onStop,
                  icon: Icon(Icons.stop_circle_outlined,
                      size: 16 * scale, color: nightColors.muted),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tight(Size(22 * scale, 22 * scale)),
                ),
              IconButton(
                onPressed: onSettings,
                icon: Icon(Icons.settings_outlined,
                    size: 16 * scale, color: nightColors.muted),
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tight(Size(22 * scale, 22 * scale)),
              ),
            ],
          ),
          SizedBox(height: 3 * scale),
          Text(
            metrics.compactHint ? l10n.hintBarShort : l10n.hintBar,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9 * scale, color: nightColors.muted),
          ),
        ],
      ),
    );
  }
}

class _DeleteConfirm extends StatelessWidget {
  const _DeleteConfirm({
    required this.l10n,
    required this.scale,
    required this.name,
    required this.onConfirm,
    required this.onCancel,
  });

  final L10n l10n;
  final double scale;
  final String name;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: nightColors.bgDeep.withValues(alpha: 0.92),
      child: Center(
        child: Container(
          width: 300 * scale,
          padding: EdgeInsets.all(16 * scale),
          decoration: BoxDecoration(
            color: nightColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: nightColors.error),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${l10n.delete} $name?',
                style: TextStyle(
                  fontSize: 15 * scale,
                  fontWeight: FontWeight.w700,
                  color: nightColors.text,
                ),
              ),
              SizedBox(height: 6 * scale),
              Text(
                l10n.deleteConfirm,
                style: TextStyle(fontSize: 11 * scale, color: nightColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
