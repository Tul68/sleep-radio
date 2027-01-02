import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';

import 'desktop_input.dart';
import 'environment.dart';
import 'media_session.dart';
import 'radio_backend.dart';
import 'radio_controller.dart';
import 'radio_directory.dart';
import 'search_controller.dart';
import 'sleep_timer.dart';
import 'storage.dart';
import 'strings.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

/// Root widget: wires storage, radio transport, input, the system media
/// session, the offline directory and the controller-driven shell.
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
  late L10n l10n = L10n.fromLanguage(widget.language ?? gizletLanguage());
  late final RadioLibrary library =
      RadioLibrary(widget.storage ?? RadioStorage.create());
  late final RadioBackend backend =
      widget.backend ?? (isGizletDevice() ? GizletRadioBackend() : PreviewRadioBackend());
  late final RadioController player =
      RadioController(backend: backend, library: library);
  late final SleepTimer timer = SleepTimer(now: widget.clock);
  late final RadioDirectory directory = RadioDirectory();
  late final StationSearchController search = StationSearchController(
    directory: directory,
    library: library,
    l10n: l10n,
  );
  late final SleepMediaSession media = SleepMediaSession(
    library: library,
    player: player,
    l10n: l10n,
  );
  late final Future<void> loadAll = _loadAll();
  DesktopGizletInput? _desktopInput;
  late final GizletInput input = _resolveInput();

  GizletInput _resolveInput() {
    if (widget.input != null) return widget.input!;
    if (hasGizletInput()) return GizletInput.instance;
    final desktop = DesktopGizletInput();
    _desktopInput = desktop;
    return desktop.input;
  }

  Future<void> _loadAll() async {
    await Future.wait([library.load(), directory.load()]);
    player.applySettings();
    if (library.settings.resumeLast) {
      final station = library.stationById(library.lastStationId ?? '');
      if (station != null) await player.tune(station, remember: false);
    }
  }

  void _changeLanguage(String? language) {
    final effective = language ?? gizletLanguage();
    final next = L10n.fromLanguage(effective);
    unawaited(library.updateSettings(library.settings.copyWith(
      language: language,
    )));
    setState(() => l10n = next);
    media.l10n = next;
    media.refresh();
    search.updateL10n(next);
  }

  String get languageLabel {
    final override = library.settings.language;
    if (override == null) return l10n.settingsLanguageAuto;
    return override.toLowerCase().startsWith('zh') ? '中文' : 'English';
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
    search.dispose();
    player.dispose();
    library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        setActivePalette(paletteById(library.settings.theme));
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
              future: loadAll,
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
                    directory: directory,
                    search: search,
                    languageLabel: languageLabel,
                    onLanguageChange: _changeLanguage,
                    clock: widget.clock ?? DateTime.now,
                    onExit: widget.onExit ?? SystemNavigator.pop,
                  ),
                );
              },
            ),
          ),
      ),
        );
      },
    );
  }
}
