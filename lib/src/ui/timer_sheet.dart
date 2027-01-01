import 'package:flutter/material.dart';

import '../sleep_timer.dart';
import '../strings.dart';
import 'theme.dart';

/// Controller-driven sleep-timer chooser with custom minutes and snooze.
class TimerSheet extends StatefulWidget {
  const TimerSheet({
    super.key,
    required this.l10n,
    required this.scale,
    required this.selected,
    required this.fadeSeconds,
    required this.onSelect,
    required this.onCustom,
    required this.onClose,
  });

  final L10n l10n;
  final double scale;
  final SleepTimerOption selected;
  final int fadeSeconds;
  final ValueChanged<SleepTimerOption> onSelect;
  final ValueChanged<int> onCustom;
  final VoidCallback onClose;

  @override
  State<TimerSheet> createState() => _TimerSheetState();
}

class _TimerSheetState extends State<TimerSheet> {
  int custom = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final scale = widget.scale;
    return Material(
      color: nightColors.bgDeep.withValues(alpha: 0.92),
      child: Center(
        child: LayoutBuilder(builder: (context, constraints) {
          return Container(
            width: (constraints.maxWidth - 20 * scale).clamp(180.0, 360 * scale),
            constraints: BoxConstraints(maxHeight: constraints.maxHeight - 16 * scale),
            padding: EdgeInsets.all(14 * scale),
            decoration: BoxDecoration(
              color: nightColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nightColors.accent, width: 1.5),
            ),
            child: FocusTraversalGroup(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bedtime_outlined,
                            size: 20 * scale, color: nightColors.accent),
                        SizedBox(width: 8 * scale),
                        Expanded(
                          child: Text(
                            l10n.timerTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                      '${l10n.timerHint} · ${l10n.timerFade} '
                      '${widget.fadeSeconds}${l10n.timerSeconds}',
                      style: TextStyle(fontSize: 10 * scale, color: nightColors.muted),
                    ),
                    SizedBox(height: 10 * scale),
                    for (final option in SleepTimerOption.values) ...[
                      _OptionTile(
                        label: l10n.timerChoice(option.minutes),
                        selected: option == widget.selected,
                        scale: scale,
                        autofocus: option == widget.selected,
                        onTap: () => widget.onSelect(option),
                      ),
                      SizedBox(height: 5 * scale),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: _OptionTile(
                            label: '-5',
                            selected: false,
                            scale: scale,
                            autofocus: false,
                            onTap: () => setState(
                              () => custom = (custom - 5) < 5 ? 5 : custom - 5,
                            ),
                          ),
                        ),
                        SizedBox(width: 5 * scale),
                        Expanded(
                          flex: 3,
                          child: _OptionTile(
                            label: '${l10n.timerCustom} $custom ${l10n.timerMinutes}',
                            selected: false,
                            scale: scale,
                            autofocus: false,
                            onTap: () => widget.onCustom(custom),
                          ),
                        ),
                        SizedBox(width: 5 * scale),
                        Expanded(
                          child: _OptionTile(
                            label: '+5',
                            selected: false,
                            scale: scale,
                            autofocus: false,
                            onTap: () => setState(
                              () => custom = (custom + 5) > 600 ? 600 : custom + 5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 5 * scale),
                    _OptionTile(
                      label: l10n.timerSnooze,
                      selected: false,
                      scale: scale,
                      autofocus: false,
                      onTap: () => widget.onCustom(10),
                    ),
                    SizedBox(height: 5 * scale),
                    _OptionTile(
                      label: l10n.cancel,
                      selected: false,
                      scale: scale,
                      autofocus: false,
                      onTap: widget.onClose,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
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
                padding: EdgeInsets.symmetric(horizontal: 10 * scale),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12 * scale,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: nightColors.text,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_circle,
                          size: 15 * scale, color: nightColors.accent),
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
