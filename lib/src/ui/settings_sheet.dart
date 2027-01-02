import 'package:flutter/material.dart';

import '../radio_controller.dart';
import '../radio_directory.dart';
import '../spectrum_source.dart';
import '../strings.dart';
import 'theme.dart';

/// Settings + playback diagnostics. All commands arrive as Gizlet buttons
/// from the shell, so this widget stays purely presentational.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.player,
    required this.library,
    required this.directory,
    required this.l10n,
    required this.scale,
    required this.languageLabel,
    required this.spectrumSource,
    required this.onClose,
  });

  final RadioController player;
  final RadioLibrary library;
  final RadioDirectory directory;
  final L10n l10n;
  final double scale;
  final String languageLabel;
  final SpectrumSource spectrumSource;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: nightColors.bgDeep.withValues(alpha: 0.94),
      child: Center(
        child: LayoutBuilder(builder: (context, constraints) {
          final width =
              (constraints.maxWidth - 24 * scale).clamp(180.0, 420 * scale);
          return Container(
            width: width,
            constraints: BoxConstraints(maxHeight: constraints.maxHeight - 16 * scale),
            padding: EdgeInsets.all(14 * scale),
            decoration: BoxDecoration(
              color: nightColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: nightColors.accent, width: 1.5),
            ),
            child: ListenableBuilder(
              listenable: Listenable.merge([player, library]),
              builder: (context, _) => SingleChildScrollView(
                child: FocusTraversalGroup(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.settings_outlined,
                              size: 18 * scale, color: nightColors.accent),
                          SizedBox(width: 6 * scale),
                          Expanded(
                            child: Text(
                              l10n.settingsTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16 * scale,
                                fontWeight: FontWeight.w700,
                                color: nightColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8 * scale),
                      _Row(
                        label: l10n.volume,
                        value: '${(player.effectiveVolume * 100).round()}%'
                            '${player.muted ? ' · ${l10n.muted}' : ''}',
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.settingsFade,
                        value: '${library.settings.fadeSeconds} ${l10n.timerSeconds}',
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.settingsResume,
                        value: library.settings.resumeLast ? l10n.on : l10n.off,
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.settingsLanguage,
                        value: languageLabel,
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.settingsTheme,
                        value: l10n.themeName(library.settings.theme),
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.settingsVisualizer,
                        value: l10n.vizName(library.settings.visualizer),
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.vizSource,
                        value: l10n.vizSourceName(spectrumSource.isReal),
                        scale: scale,
                      ),
                      SizedBox(height: 8 * scale),
                      Text(
                        l10n.diagTitle,
                        style: TextStyle(
                          fontSize: 12 * scale,
                          fontWeight: FontWeight.w700,
                          color: nightColors.cool,
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      _Row(
                        label: l10n.diagStatus,
                        value: player.status.name,
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagUrl,
                        value: player.current?.url ?? l10n.diagNone,
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagError,
                        value: player.error ?? l10n.diagNone,
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagCustom,
                        value: '${library.custom.length}',
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagDirectory,
                        value: '${directory.entries.length}',
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagLast,
                        value: library.lastStationId ?? l10n.diagNone,
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagLines,
                        value: '${(player.current?.candidates.length ?? 1) - 1}',
                        scale: scale,
                      ),
                      _Row(
                        label: l10n.diagAttempt,
                        value: player.reconnecting ? '${player.attempt}' : '0',
                        scale: scale,
                      ),
                      SizedBox(height: 8 * scale),
                      Text(
                        l10n.settingsHint,
                        style: TextStyle(
                          fontSize: 9 * scale,
                          color: nightColors.muted,
                        ),
                      ),
                      SizedBox(height: 6 * scale),
                      _CloseButton(
                        label: l10n.cancel,
                        scale: scale,
                        onTap: onClose,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.scale});

  final String label;
  final String value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2 * scale),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88 * scale,
            child: Text(
              label,
              style: TextStyle(fontSize: 11 * scale, color: nightColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11 * scale, color: nightColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({
    required this.label,
    required this.scale,
    required this.onTap,
  });

  final String label;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return Material(
          color: focused ? nightColors.focus : nightColors.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 30 * scale,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: focused ? nightColors.accent : nightColors.border,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(fontSize: 12 * scale, color: nightColors.text),
              ),
            ),
          ),
        );
      }),
    );
  }
}
