import 'dart:async';

import 'package:flutter/services.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';

/// Desktop development fallback for native desktop runs where neither the
/// flutter-pi `gizlet/input` channel nor the browser `gizletInput` host exists.
/// Uses gizlet/device-input's documented default keys so GizletInputScope
/// drives the UI identically across handheld, web and desktop.
///
/// Adapted from gizlet/live's DesktopGizletInput (MIT License,
/// Copyright (c) 2026 gizlet); see ASSETS.md.
class DesktopGizletInput {
  DesktopGizletInput() {
    _activeCount++;
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  static int _activeCount = 0;

  bool _disposed = false;

  static const _keys = <PhysicalKeyboardKey, GizletButton>{
    PhysicalKeyboardKey.arrowUp: GizletButton.up,
    PhysicalKeyboardKey.keyW: GizletButton.up,
    PhysicalKeyboardKey.arrowDown: GizletButton.down,
    PhysicalKeyboardKey.keyS: GizletButton.down,
    PhysicalKeyboardKey.arrowLeft: GizletButton.left,
    PhysicalKeyboardKey.keyA: GizletButton.left,
    PhysicalKeyboardKey.arrowRight: GizletButton.right,
    PhysicalKeyboardKey.keyD: GizletButton.right,
    PhysicalKeyboardKey.space: GizletButton.a,
    PhysicalKeyboardKey.enter: GizletButton.a,
    PhysicalKeyboardKey.numpadEnter: GizletButton.a,
    PhysicalKeyboardKey.keyK: GizletButton.a,
    PhysicalKeyboardKey.backspace: GizletButton.b,
    PhysicalKeyboardKey.keyJ: GizletButton.b,
    PhysicalKeyboardKey.keyI: GizletButton.x,
    PhysicalKeyboardKey.keyU: GizletButton.y,
    PhysicalKeyboardKey.keyQ: GizletButton.l1,
    PhysicalKeyboardKey.keyE: GizletButton.r1,
    PhysicalKeyboardKey.keyO: GizletButton.select,
    PhysicalKeyboardKey.keyP: GizletButton.start,
  };

  final StreamController<GizletInputState> _controller =
      StreamController<GizletInputState>.broadcast();
  final Set<PhysicalKeyboardKey> _down = {};
  late final GizletInput input = GizletInput(_controller.stream);

  int _buttonsBitmask() {
    var bits = 0;
    for (final key in _down) {
      final button = _keys[key];
      if (button != null) bits |= button.bit;
    }
    return bits;
  }

  void _clear() {
    if (_down.isEmpty) return;
    _down.clear();
    if (!_controller.isClosed) {
      _controller.add(GizletInputState.idle);
    }
  }

  bool _onKey(KeyEvent event) {
    final physical = event.physicalKey;
    if (event is KeyUpEvent) {
      if (_down.remove(physical)) {
        if (!_controller.isClosed) {
          _controller.add(GizletInputState(buttons: _buttonsBitmask()));
        }
        return true;
      }
      return false;
    }
    if (physical == PhysicalKeyboardKey.metaLeft ||
        physical == PhysicalKeyboardKey.metaRight) {
      _clear();
      return false;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return false;
    }
    final button = _keys[physical];
    if (button == null) return false;
    if (event is KeyDownEvent) {
      final wasDown = _down.contains(physical);
      _down.add(physical);
      if (!_controller.isClosed) {
        _controller.add(
          GizletInputState(
            buttons: _buttonsBitmask(),
            presses: wasDown ? 0 : button.bit,
          ),
        );
      }
      return true;
    }
    return event is KeyRepeatEvent && _down.contains(physical);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _activeCount--;
    HardwareKeyboard.instance.removeHandler(_onKey);
    _down.clear();
    _controller.close();
  }
}
