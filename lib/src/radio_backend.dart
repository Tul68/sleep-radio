import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Audio transport for a live (non-seekable) radio stream.
abstract class RadioBackend {
  /// Starts [url]; completes once playback is confirmed, or throws on error.
  /// Later failures are reported to [onError].
  Future<void> start(String url, ValueChanged<String> onError);

  Future<void> stop();
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

/// Plays audio-only streams through flutter-pi's GStreamer-backed audioplayers
/// plugin, which speaks the `xyz.luan/audioplayers` protocol.
///
/// Protocol adapted from gizlet/live's GizletRadio (MIT License,
/// Copyright (c) 2026 gizlet); see ASSETS.md.
class GizletRadioBackend implements RadioBackend {
  GizletRadioBackend() : _id = 'sleep-radio-${_next++}';

  static const _channel = MethodChannel('xyz.luan/audioplayers');
  static int _next = 0;

  final String _id;
  StreamSubscription<Object?>? _events;
  ValueChanged<String>? _onError;
  double _volume = 1.0;

  Map<String, Object?> _args([Map<String, Object?> extra = const {}]) => {
        'playerId': _id,
        ...extra,
      };

  @override
  Future<void> start(String url, ValueChanged<String> onError) async {
    await stop();
    _onError = onError;
    final prepared = Completer<void>();
    await _channel.invokeMethod<void>('create', _args());
    _events = EventChannel('xyz.luan/audioplayers/events/$_id')
        .receiveBroadcastStream()
        .listen(
      (event) {
        if (event is Map &&
            event['event'] == 'audio.onPrepared' &&
            event['value'] == true &&
            !prepared.isCompleted) {
          prepared.complete();
          return;
        }
        if (event is Map && event['event'] == 'audio.onError') {
          final message = '${event['value'] ?? 'stream error'}';
          final handler = _onError;
          if (prepared.isCompleted) {
            handler?.call(message);
          } else if (!prepared.isCompleted) {
            prepared.completeError(Exception(message));
          }
        }
      },
      onError: (Object error) {
        final message = error is PlatformException
            ? (error.message ?? error.code)
            : error.toString();
        if (prepared.isCompleted) {
          _onError?.call(message);
        } else {
          prepared.completeError(error);
        }
      },
    );
    await _channel.invokeMethod<void>(
      'setSourceUrl',
      _args({'url': url, 'isLocal': false}),
    );
    await _channel.invokeMethod<void>('setVolume', _args({'volume': _volume}));
    await _channel.invokeMethod<void>('resume', _args());
    await prepared.future.timeout(const Duration(seconds: 20));
  }

  @override
  Future<void> stop() async {
    _onError = null;
    await _events?.cancel();
    _events = null;
    try {
      await _channel.invokeMethod<void>('dispose', _args());
    } on MissingPluginException {
      // Ignore on hosts without the runner.
    } on PlatformException {
      // Ignore if the player was already gone.
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    try {
      await _channel.invokeMethod<void>(
        'setVolume',
        _args({'volume': _volume}),
      );
    } on MissingPluginException {
      // Preview hosts do not have a GStreamer player.
    }
  }

  @override
  Future<void> dispose() => stop();
}

/// Desktop / browser UI preview when no handheld GStreamer runner exists.
/// It simulates the Connecting -> Playing transition so focus, timer and
/// media-session logic remain testable without hardware.
class PreviewRadioBackend implements RadioBackend {
  @override
  Future<void> start(String url, ValueChanged<String> onError) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> dispose() async {}
}
