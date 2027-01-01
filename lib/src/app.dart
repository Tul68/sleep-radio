import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';

import 'desktop_input.dart';
import 'environment.dart';
import 'media_session.dart';
import 'radio_backend.dart';
import 'radio_controller.dart';
import 'sleep_timer.dart';
import 'storage.dart';
import 'strings.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

/// Root widget: wires storage, radio transport, input, the system media
/// session and the controller-driven shell.
class SleepRadioApp extends StatefulWidget {
  const SleepRadioApp({
    super.key,
    this.storage,
    this.input,
    this.backend,
    this.language,
    this.clock,
    this.onExit,
  });

  final RadioStorage? storage;
  final GizletInput? input;
  final RadioBackend? backend;
  final String? language;
  final DateTime Function()? clock;
  final VoidCallback? onExit;

  @override
  State<SleepRadioApp> createState() => _SleepRadioAppState();
}

class _SleepRadioAppState extends State<SleepRadioApp> {
  late final L10n l10n = L10n.fromLanguage(widget.language ?? gizletLanguage());
  late final RadioLibrary library =
      RadioLibrary(widget.storage ?? RadioStorage.create());
  late final RadioBackend backend =
      widget.backend ?? (isGizletDevice() ? GizletRadioBackend() : PreviewRadioBackend());
  late final RadioController player =
      RadioController(backend: backend, library: library);
  late final SleepTimer timer = SleepTimer(now: widget.clock);
  late final SleepMediaSession media = SleepMediaSession(
    library: library,
    player: player,
    l10n: l10n,
  );
  late final Future<void> loadLibrary = library.load();
  DesktopGizletInput? _desktopInput;
  late final GizletInput input = _resolveInput();

  GizletInput _resolveInput() {
    if (widget.input != null) return widget.input!;
    if (hasGizletInput()) return GizletInput.instance;
    final desktop = DesktopGizletInput();
    _desktopInput = desktop;
    return desktop.input;
  }

  @override
  void initState() {
    super.initState();
    media.start();
  }

  @override
  void dispose() {
    _desktopInput?.dispose();
    media.dispose();
    player.dispose();
    library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: nightTheme(),
      shortcuts: const <ShortcutActivator, Intent>{},
      home: GizletInputScope(
        input: input,
        child: Scaffold(
          backgroundColor: nightColors.bg,
          body: FutureBuilder<void>(
            future: loadLibrary,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Center(
                  child: CircularProgressIndicator(color: nightColors.accent),
                );
              }
              return SafeArea(
                child: SleepRadioShell(
                  player: player,
                  library: library,
                  timer: timer,
                  l10n: l10n,
                  clock: widget.clock ?? DateTime.now,
                  onExit: widget.onExit ?? SystemNavigator.pop,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
