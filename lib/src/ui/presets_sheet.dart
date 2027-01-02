import 'package:flutter/material.dart';

import '../radio_controller.dart';
import '../strings.dart';
import 'theme.dart';

/// Six one-touch slots, modelled on a radio's preset buttons. A plays the
/// focused slot; the shell maps Y to "store current" and X to "clear".
class PresetsSheet extends StatelessWidget {
  const PresetsSheet({
    super.key,
    required this.l10n,
    required this.scale,
    required this.library,
    required this.onPlay,
    required this.onFocus,
  });

  final L10n l10n;
  final double scale;
  final RadioLibrary library;
  final ValueChanged<int> onPlay;
  final ValueChanged<int?> onFocus;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: nightColors.bgDeep.withValues(alpha: 0.94),
      child: Center(
        child: LayoutBuilder(builder: (context, constraints) {
          final width = (constraints.maxWidth - 24 * scale)
              .clamp(180.0, 460 * scale);
          final columns = width >= 420 * scale ? 2 : 1;
          final rows = (RadioLibrary.presetCount / columns).ceil();
          final height = (74 * scale + rows * 46 * scale)
              .clamp(0.0, constraints.maxHeight - 16 * scale);
          return Container(
            width: width,
            height: height,
            padding: EdgeInsets.all(14 * scale),
            decoration: BoxDecoration(
              color: nightColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: nightColors.accent, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.radio_button_checked,
                        size: 18 * scale, color: nightColors.accent),
                    SizedBox(width: 6 * scale),
                    Expanded(
                      child: Text(
                        l10n.presetsTitle,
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
                SizedBox(height: 6 * scale),
                Expanded(
                  child: FocusTraversalGroup(
                    child: GridView.count(
                      crossAxisCount: columns,
                      childAspectRatio:
                          (width - 28 * scale) / columns / (40 * scale),
                      crossAxisSpacing: 6 * scale,
                      mainAxisSpacing: 6 * scale,
                      children: [
                        for (var i = 0; i < RadioLibrary.presetCount; i++)
                          _PresetSlot(
                            index: i,
                            scale: scale,
                            label: _label(i),
                            onTap: () => onPlay(i),
                            onFocus: onFocus,
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 6 * scale),
                Text(
                  l10n.presetsHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9 * scale, color: nightColors.muted),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  String _label(int index) {
    final station = library.stationById(library.presets[index] ?? '');
    return station == null ? l10n.presetsEmpty : station.name(l10n);
  }
}

class _PresetSlot extends StatelessWidget {
  const _PresetSlot({
    required this.index,
    required this.scale,
    required this.label,
    required this.onTap,
    required this.onFocus,
  });

  final int index;
  final double scale;
  final String label;
  final VoidCallback onTap;
  final ValueChanged<int?> onFocus;

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: index == 0,
      onFocusChange: (focused) => onFocus(focused ? index : null),
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return Material(
          color: focused ? nightColors.focus : nightColors.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.symmetric(horizontal: 10 * scale),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: focused ? nightColors.accent : nightColors.border,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 13 * scale,
                      fontWeight: FontWeight.w700,
                      color: nightColors.accent,
                    ),
                  ),
                  SizedBox(width: 8 * scale),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11 * scale, color: nightColors.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
