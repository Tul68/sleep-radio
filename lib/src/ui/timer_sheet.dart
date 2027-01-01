import 'package:flutter/material.dart';

import '../sleep_timer.dart';
import '../strings.dart';
import 'theme.dart';

/// Controller-driven sleep-timer chooser shown over the station list.
class TimerSheet extends StatelessWidget {
  const TimerSheet({
    super.key,
    required this.l10n,
    required this.scale,
    required this.selected,
    required this.onSelect,
    required this.onClose,
  });

  final L10n l10n;
  final double scale;
  final SleepTimerOption selected;
  final ValueChanged<SleepTimerOption> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: nightColors.bgDeep.withValues(alpha: 0.92),
      child: Center(
        child: Container(
          width: 360 * scale,
          padding: EdgeInsets.all(16 * scale),
          decoration: BoxDecoration(
            color: nightColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: nightColors.accent, width: 1.5),
          ),
          child: FocusTraversalGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bedtime_outlined,
                      size: 20 * scale,
                      color: nightColors.accent,
                    ),
                    SizedBox(width: 8 * scale),
                    Expanded(
                      child: Text(
                        l10n.timerTitle,
                        style: TextStyle(
                          fontSize: 17 * scale,
                          fontWeight: FontWeight.w700,
                          color: nightColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4 * scale),
                Text(
                  l10n.timerHint,
                  style: TextStyle(
                    fontSize: 11 * scale,
                    color: nightColors.muted,
                  ),
                ),
                SizedBox(height: 12 * scale),
                for (final option in SleepTimerOption.values) ...[
                  _OptionTile(
                    label: l10n.timerChoice(option.minutes),
                    selected: option == selected,
                    scale: scale,
                    autofocus: option == selected,
                    onTap: () => onSelect(option),
                  ),
                  SizedBox(height: 6 * scale),
                ],
                SizedBox(height: 4 * scale),
                _OptionTile(
                  label: l10n.cancel,
                  selected: false,
                  scale: scale,
                  autofocus: false,
                  onTap: onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.scale,
    required this.autofocus,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double scale;
  final bool autofocus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: autofocus,
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: focused
                ? nightColors.focus
                : (selected ? nightColors.surfaceRaised : nightColors.bg),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 32 * scale,
                padding: EdgeInsets.symmetric(horizontal: 12 * scale),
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
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13 * scale,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: nightColors.text,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_circle,
                        size: 16 * scale,
                        color: nightColors.accent,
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
