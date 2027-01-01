import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';

import '../radio_controller.dart';
import '../sleep_timer.dart';
import '../strings.dart';
import '../stations.dart';
import 'station_editor.dart';
import 'theme.dart';
import 'timer_sheet.dart';

enum OverlayMode { none, timer, editor, deleteConfirm }

/// The single controller-driven screen: two station groups, a focusable
/// station list, a sleep-timer chip and the now-playing bar.
class SleepRadioShell extends StatefulWidget {
  const SleepRadioShell({
    super.key,
    required this.player,
    required this.library,
    required this.timer,
    required this.l10n,
    required this.clock,
    this.initialGroup = StationGroup.relax,
    this.initialOverlay = OverlayMode.none,
    this.initialCountdown,
    this.onExit,
  });

  final RadioController player;
  final RadioLibrary library;
  final SleepTimer timer;
  final L10n l10n;
  final DateTime Function() clock;
  final StationGroup initialGroup;
  final OverlayMode initialOverlay;
  final Duration? initialCountdown;
  final VoidCallback? onExit;

  @override
  State<SleepRadioShell> createState() => _SleepRadioShellState();
}

class _SleepRadioShellState extends State<SleepRadioShell> {
  late StationGroup group;
  late OverlayMode overlay;
  Station? deleting;
  String? focusedStationId;
  String? toast;
  Timer? ticker;
  Timer? toastTimer;
  Duration? frozenCountdown;

  RadioController get player => widget.player;
  RadioLibrary get library => widget.library;
  SleepTimer get timer => widget.timer;
  L10n get l10n => widget.l10n;

  @override
  void initState() {
    super.initState();
    group = widget.initialGroup;
    overlay = widget.initialOverlay;
    frozenCountdown = widget.initialCountdown;
    player.addListener(_onPlayerChanged);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    player.removeListener(_onPlayerChanged);
    ticker?.cancel();
    toastTimer?.cancel();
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

  void _selectGroup(StationGroup next) {
    if (group == next) return;
    setState(() {
      group = next;
      focusedStationId = null;
    });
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

  void _closeOverlay() {
    setState(() {
      overlay = OverlayMode.none;
      deleting = null;
    });
  }

  void _openEditor() {
    setState(() => overlay = OverlayMode.editor);
  }

  Future<void> _saveStation(Station station) async {
    await library.add(station);
    setState(() {
      group = station.group;
      overlay = OverlayMode.none;
    });
    _showToast(l10n.saved);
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

    switch (button) {
      case GizletButton.l1:
        _selectGroup(StationGroup.relax);
        return true;
      case GizletButton.r1:
        _selectGroup(StationGroup.regular);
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
        } else if (timer.isActive) {
          timer.cancel();
          _showToast(l10n.timerOff);
        } else {
          _chooseTimer(SleepTimerOption.minutes30);
        }
        return true;
      case GizletButton.start:
        _openEditor();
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
    final size = MediaQuery.sizeOf(context);
    final scale = uiScale(size);
    final stations = library.stations(group);
    final countdown = frozenCountdown ?? timer.remaining(at: widget.clock());
    final current = player.current;
    final playingHere = current != null && current.group == group && player.isActive;

    return Actions(
      actions: {
        GizletButtonIntent: CallbackAction<GizletButtonIntent>(
          onInvoke: _onButton,
        ),
      },
      child: ListenableBuilder(
        listenable: Listenable.merge([player, library]),
        builder: (context, _) => DefaultTextStyle(
          style: const TextStyle(
            fontFamily: appFontFamily,
            fontFamilyFallback: appFontFallback,
            color: nightColors.text,
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  _Header(
                    l10n: l10n,
                    scale: scale,
                    group: group,
                    countdown: countdown,
                    onGroupTap: _selectGroup,
                    onTimerTap: _openTimer,
                  ),
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey(group),
                      child: FocusTraversalGroup(
                        child: ListView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14 * scale,
                            vertical: 8 * scale,
                          ),
                          itemCount: stations.length + 1,
                          itemBuilder: (context, index) {
                            if (index == stations.length) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  top: 6 * scale,
                                  bottom: 10 * scale,
                                ),
                                child: _AddTile(
                                  l10n: l10n,
                                  scale: scale,
                                  onTap: _openEditor,
                                ),
                              );
                            }
                            final station = stations[index];
                            final active = current?.id == station.id && player.isActive;
                            return Padding(
                              padding: EdgeInsets.only(bottom: 6 * scale),
                              child: _StationTile(
                                l10n: l10n,
                                scale: scale,
                                station: station,
                                active: active,
                                autofocus: index == 0 && playingHere == false,
                                onFocusChange: (focused) {
                                  if (focused && mounted) {
                                    setState(
                                      () => focusedStationId = station.id,
                                    );
                                  }
                                },
                                onTap: () => unawaited(_play(station)),
                                onDelete: station.custom
                                    ? () => setState(() {
                                          deleting = station;
                                          overlay = OverlayMode.deleteConfirm;
                                        })
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  _NowPlayingBar(
                    l10n: l10n,
                    scale: scale,
                    player: player,
                    countdown: countdown,
                    onRetry: () => unawaited(player.retry()),
                    onStop: () => unawaited(player.stop(clearCurrent: false)),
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
                  onSelect: _chooseTimer,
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
          ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.l10n,
    required this.scale,
    required this.group,
    required this.countdown,
    required this.onGroupTap,
    required this.onTimerTap,
  });

  final L10n l10n;
  final double scale;
  final StationGroup group;
  final Duration? countdown;
  final ValueChanged<StationGroup> onGroupTap;
  final VoidCallback onTimerTap;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      child: Container(
        padding: EdgeInsets.fromLTRB(
          14 * scale,
          10 * scale,
          14 * scale,
          8 * scale,
        ),
        decoration: const BoxDecoration(
          color: nightColors.bgDeep,
          border: Border(bottom: BorderSide(color: nightColors.border)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.nightlight_round,
              size: 22 * scale,
              color: nightColors.accent,
            ),
            SizedBox(width: 8 * scale),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.appName,
                    style: TextStyle(
                      fontSize: 17 * scale,
                      fontWeight: FontWeight.w800,
                      color: nightColors.text,
                    ),
                  ),
                  Text(
                    l10n.tagline,
                    style: TextStyle(
                      fontSize: 10 * scale,
                      color: nightColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            _TabChip(
              label: l10n.tabRelax,
              icon: Icons.spa_outlined,
              selected: group == StationGroup.relax,
              scale: scale,
              onTap: () => onGroupTap(StationGroup.relax),
            ),
            SizedBox(width: 6 * scale),
            _TabChip(
              label: l10n.tabRegular,
              icon: Icons.radio_outlined,
              selected: group == StationGroup.regular,
              scale: scale,
              onTap: () => onGroupTap(StationGroup.regular),
            ),
            SizedBox(width: 6 * scale),
            _TimerChip(
              l10n: l10n,
              scale: scale,
              countdown: countdown,
              onTap: onTimerTap,
            ),
          ],
        ),
      ),
    );
  }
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
                height: 32 * scale,
                padding: EdgeInsets.symmetric(horizontal: 9 * scale),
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
                    Icon(icon, size: 14 * scale, color: nightColors.cool),
                    SizedBox(width: 4 * scale),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12 * scale,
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
                height: 32 * scale,
                padding: EdgeInsets.symmetric(horizontal: 9 * scale),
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
                    Icon(
                      Icons.timer_outlined,
                      size: 14 * scale,
                      color: nightColors.accent,
                    ),
                    SizedBox(width: 4 * scale),
                    Text(
                      active
                          ? '${l10n.timerActive} ${l10n.countdown(countdown!)}'
                          : l10n.timerTitle,
                      style: TextStyle(
                        fontSize: 12 * scale,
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
    required this.autofocus,
    required this.onTap,
    this.onFocusChange,
    this.onDelete,
  });

  final L10n l10n;
  final double scale;
  final Station station;
  final bool active;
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
                : (active ? nightColors.surfaceRaised : nightColors.surface),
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
                          color: active
                              ? nightColors.bgDeep
                              : nightColors.cool,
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
                    if (onDelete != null)
                      Icon(
                        Icons.delete_outline,
                        size: 14 * scale,
                        color: nightColors.muted,
                      ),
                    if (active) ...[
                      SizedBox(width: 6 * scale),
                      Icon(
                        Icons.graphic_eq,
                        size: 18 * scale,
                        color: nightColors.accent,
                      ),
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
    required this.onTap,
  });

  final L10n l10n;
  final double scale;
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
                    Icon(Icons.add_circle_outline,
                        size: 18 * scale, color: nightColors.accent),
                    SizedBox(width: 8 * scale),
                    Text(
                      l10n.addStation,
                      style: TextStyle(
                        fontSize: 13 * scale,
                        fontWeight: FontWeight.w600,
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

class _NowPlayingBar extends StatelessWidget {
  const _NowPlayingBar({
    required this.l10n,
    required this.scale,
    required this.player,
    required this.countdown,
    required this.onRetry,
    required this.onStop,
  });

  final L10n l10n;
  final double scale;
  final RadioController player;
  final Duration? countdown;
  final VoidCallback onRetry;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final station = player.current;
    final statusText = switch (player.status) {
      PlaybackStatus.connecting => l10n.connecting,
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
        14 * scale,
        8 * scale,
        14 * scale,
        8 * scale,
      ),
      decoration: const BoxDecoration(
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
                width: 60 * scale,
                child: LinearProgressIndicator(
                  value: player.effectiveVolume,
                  minHeight: 4 * scale,
                  backgroundColor: nightColors.surface,
                  valueColor:
                      const AlwaysStoppedAnimation(nightColors.accent),
                ),
              ),
              SizedBox(width: 8 * scale),
              Expanded(
                child: Text(
                  station == null ? statusText : '${station.name(l10n)} · $statusText',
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
                  child: Text(
                    l10n.retry,
                    style: TextStyle(fontSize: 11 * scale),
                  ),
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
            ],
          ),
          SizedBox(height: 3 * scale),
          Text(
            l10n.hintBar,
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
