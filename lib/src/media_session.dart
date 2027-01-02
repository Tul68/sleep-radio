import 'dart:async';

import 'package:flutter_gizlet/media.dart';

import 'radio_controller.dart';
import 'strings.dart';
import 'stations.dart';

/// Reports what Sleep Radio plays to Gizlet OS for the FN menu, the Now Playing
/// dock and background playback, and carries out commands sent back to us.
class SleepMediaSession {
  SleepMediaSession({
    required this.library,
    required this.player,
    required this.l10n,
    GizletMediaSession? session,
  }) : session = session ?? GizletMediaSession();

  final RadioLibrary library;
  final RadioController player;
  L10n l10n;
  final GizletMediaSession session;

  /// Only transport commands are exposed to the system. Switching stations
  /// from the FN menu / Now Playing dock can interrupt the fade-out timer or
  /// restart a stream the user settled on, so it stays an in-app L/R action.
  static const actions = {
    MediaAction.play,
    MediaAction.pause,
    MediaAction.stop,
  };

  StreamSubscription<MediaCommand>? _commands;
  Station? _paused;
  bool _started = false;
  Future<void> _syncing = Future.value();
  String? _infoKey;
  MediaState? _state;

  void start() {
    if (_started) return;
    _started = true;
    player.addListener(_onChanged);
    library.addListener(_onChanged);
    _commands = session.commands.listen(handle);
    _onChanged();
  }

  /// Re-report info after a language change.
  void refresh() => _onChanged();

  Future<void> dispose() async {
    if (!_started) return;
    _started = false;
    player.removeListener(_onChanged);
    library.removeListener(_onChanged);
    await _commands?.cancel();
    _commands = null;
    await _syncing;
    if (_state != null) await session.end();
  }

  Future<void> handle(MediaCommand command) async {
    switch (command) {
      case MediaPlay():
        final station = player.isActive
            ? null
            : _paused ?? player.current ?? library.stationById(library.lastStationId ?? '');
        if (station != null) await _tune(station);
      case MediaPause():
        final station = player.current;
        if (station == null || !player.isActive) return;
        _paused = station;
        await player.stop(clearCurrent: false);
      case MediaStop():
        _paused = null;
        await player.stop(clearCurrent: false);
      case MediaNext():
      case MediaPrevious():
      case MediaSkipTo():
        break; // Not advertised; never change stations from the background.
      case MediaSeek():
        break; // Live streams have no seek position.
    }
  }

  Future<void> _tune(Station station) async {
    _paused = null;
    await player.tune(station);
  }

  void _onChanged() {
    if (!_started) return;
    if (player.isActive) _paused = null;
    _syncing = _syncing.then((_) => _sync()).catchError((Object _) {});
  }

  Future<void> _sync() async {
    if (!_started) return;
    final station = player.current ?? _paused;
    final state = switch (player.status) {
      PlaybackStatus.connecting || PlaybackStatus.playing => MediaState.playing,
      PlaybackStatus.idle when _paused != null => MediaState.paused,
      _ => MediaState.stopped,
    };

    if (station == null) {
      if (_state != null && _state != MediaState.stopped) {
        _state = MediaState.stopped;
        await session.setState(MediaState.stopped);
      }
      return;
    }

    if (_state == null) await session.setActions(actions);

    final infoKey = '${station.id}|${station.name(l10n)}';
    if (infoKey != _infoKey) {
      _infoKey = infoKey;
      await session.setInfo(MediaInfo(
        title: station.name(l10n),
        artist: station.subtitle(l10n),
        duration: Duration.zero, // Live stream: no progress bar.
      ));
    }
    final list = library.stations(station.group);
    final index = list.indexWhere((item) => item.id == station.id);
    await session.setList(
      station.group.label(l10n),
      [for (final item in list) MediaItem(title: item.name(l10n), subtitle: item.subtitle(l10n))],
    );
    await session.setCurrent(index < 0 ? null : index);

    if (state != _state) {
      _state = state;
      await session.setState(state);
    }
  }
}
