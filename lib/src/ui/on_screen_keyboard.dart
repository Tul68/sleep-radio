import 'package:flutter/material.dart';

import '../strings.dart';
import 'theme.dart';

/// A D-pad friendly character picker for typing custom station names and URLs
/// on a handheld without a text IME.
class OnScreenKeyboard extends StatelessWidget {
  const OnScreenKeyboard({
    super.key,
    required this.l10n,
    required this.scale,
    required this.onCharacter,
    required this.onBackspace,
    required this.onDone,
    this.autofocus = true,
    this.firstKeyFocusNode,
  });

  final L10n l10n;
  final double scale;
  final ValueChanged<String> onCharacter;
  final VoidCallback onBackspace;
  final VoidCallback onDone;
  final bool autofocus;
  final FocusNode? firstKeyFocusNode;

  static const _rows = <String>[
    'abcdefghijklm',
    'nopqrstuvwxyz',
    '0123456789',
    ':/.-_?&=+%#@',
  ];

  @override
  Widget build(BuildContext context) {
    final keyHeight = 30.0 * scale;
    final fontSize = 12.0 * scale;
    return FocusTraversalGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in _rows)
            Row(
              children: [
                for (final char in row.split(''))
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(1.5 * scale),
                      child: _KeyButton(
                        label: char,
                        height: keyHeight,
                        fontSize: fontSize,
                        autofocus: autofocus &&
                            firstKeyFocusNode == null &&
                            row == _rows.first &&
                            char == 'a',
                        focusNode: row == _rows.first && char == 'a'
                            ? firstKeyFocusNode
                            : null,
                        onTap: () => onCharacter(char),
                      ),
                    ),
                  ),
              ],
            ),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Padding(
                  padding: EdgeInsets.all(1.5 * scale),
                  child: _KeyButton(
                    label: l10n.space,
                    height: keyHeight,
                    fontSize: fontSize,
                    onTap: () => onCharacter(' '),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(1.5 * scale),
                  child: _KeyButton(
                    label: l10n.backspace,
                    height: keyHeight,
                    fontSize: fontSize,
                    onTap: onBackspace,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(1.5 * scale),
                  child: _KeyButton(
                    label: l10n.done,
                    height: keyHeight,
                    fontSize: fontSize,
                    accent: true,
                    onTap: onDone,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.height,
    required this.fontSize,
    required this.onTap,
    this.autofocus = false,
    this.accent = false,
    this.focusNode,
  });

  final String label;
  final double height;
  final double fontSize;
  final VoidCallback onTap;
  final bool autofocus;
  final bool accent;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: focusNode,
      autofocus: autofocus,
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: focused
                ? (accent ? nightColors.accent : nightColors.focus)
                : (accent ? nightColors.surfaceRaised : nightColors.surface),
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: height,
                alignment: Alignment.center,
                decoration: focused
                    ? BoxDecoration(
                        border: Border.all(
                          color: accent
                              ? nightColors.accent
                              : nightColors.cool,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      )
                    : null,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: focused ? FontWeight.w700 : FontWeight.w500,
                    color: focused && accent
                        ? nightColors.bgDeep
                        : focused
                            ? nightColors.text
                            : nightColors.muted,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
