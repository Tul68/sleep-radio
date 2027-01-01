import 'package:flutter/material.dart';

import '../stations.dart';
import '../strings.dart';
import 'on_screen_keyboard.dart';
import 'theme.dart';

/// Add a custom station without a system IME: pick a field, type with the
/// on-screen keyboard, then save and play.
class StationEditor extends StatefulWidget {
  const StationEditor({
    super.key,
    required this.l10n,
    required this.scale,
    required this.onSave,
    required this.onCancel,
    this.initialName = '',
    this.initialUrl = '',
    this.initialError,
  });

  final L10n l10n;
  final double scale;
  final ValueChanged<Station> onSave;
  final VoidCallback onCancel;
  final String initialName;
  final String initialUrl;
  final String? initialError;

  @override
  State<StationEditor> createState() => _StationEditorState();
}

class _StationEditorState extends State<StationEditor> {
  late String name = widget.initialName;
  late String url = widget.initialUrl;
  late String? error = widget.initialError;
  bool editingUrl = false;
  int _sequence = 0;

  L10n get l10n => widget.l10n;
  double get scale => widget.scale;
  String get active => editingUrl ? url : name;

  set active(String value) {
    if (editingUrl) {
      url = value;
    } else {
      name = value;
    }
    error = null;
  }

  void _type(String char) {
    setState(() => active = active + char);
  }

  void _backspace() {
    final current = active;
    if (current.isEmpty) return;
    setState(() => active = current.substring(0, current.length - 1));
  }

  void _save() {
    if (name.trim().isEmpty) {
      setState(() => error = l10n.emptyName);
      return;
    }
    final validUrl = StationCatalog.validateUrl(url);
    if (validUrl == null) {
      setState(() {
        editingUrl = true;
        error = l10n.invalidUrl;
      });
      return;
    }
    widget.onSave(StationCatalog.customStation(
      name: name,
      url: validUrl,
      group: StationGroup.relax,
      sequence: _sequence++,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: nightColors.bgDeep.withValues(alpha: 0.96),
      padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 10 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.addTitle,
            style: TextStyle(
              fontSize: 18 * scale,
              fontWeight: FontWeight.w700,
              color: nightColors.text,
            ),
          ),
          SizedBox(height: 8 * scale),
          _Field(
            label: l10n.nameLabel,
            value: name.isEmpty ? l10n.namePlaceholder : name,
            placeholder: name.isEmpty,
            focused: !editingUrl,
            scale: scale,
            onTap: () => setState(() => editingUrl = false),
          ),
          SizedBox(height: 6 * scale),
          _Field(
            label: l10n.urlLabel,
            value: url.isEmpty ? l10n.urlPlaceholder : url,
            placeholder: url.isEmpty,
            focused: editingUrl,
            scale: scale,
            onTap: () => setState(() => editingUrl = true),
          ),
          if (error != null) ...[
            SizedBox(height: 4 * scale),
            Text(
              error!,
              style: TextStyle(fontSize: 11 * scale, color: nightColors.error),
            ),
          ],
          SizedBox(height: 8 * scale),
          Expanded(
            child: OnScreenKeyboard(
              l10n: l10n,
              scale: scale * 0.92,
              onCharacter: _type,
              onBackspace: _backspace,
              onDone: _save,
            ),
          ),
          SizedBox(height: 8 * scale),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: l10n.save,
                  accent: true,
                  scale: scale,
                  onTap: _save,
                ),
              ),
              SizedBox(width: 8 * scale),
              Expanded(
                child: _ActionButton(
                  label: l10n.cancel,
                  accent: false,
                  scale: scale,
                  onTap: widget.onCancel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.focused,
    required this.scale,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool placeholder;
  final bool focused;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(
        builder: (context) {
          final hasFocus = focused && Focus.of(context).hasFocus;
          return Material(
            color: nightColors.surface,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 38 * scale,
                padding: EdgeInsets.symmetric(horizontal: 10 * scale),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: focused ? nightColors.accent : nightColors.border,
                    width: focused ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      '$label: ',
                      style: TextStyle(
                        fontSize: 12 * scale,
                        color: nightColors.muted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12 * scale,
                          color: placeholder
                              ? nightColors.muted.withValues(alpha: 0.7)
                              : nightColors.text,
                        ),
                      ),
                    ),
                    if (focused)
                      Icon(
                        Icons.edit_outlined,
                        size: 14 * scale,
                        color: hasFocus ? nightColors.accent : nightColors.muted,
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.accent,
    required this.scale,
    required this.onTap,
  });

  final String label;
  final bool accent;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Material(
            color: accent
                ? (focused ? nightColors.accent : nightColors.surfaceRaised)
                : (focused ? nightColors.focus : nightColors.surface),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 34 * scale,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: accent ? nightColors.accent : nightColors.border,
                    width: focused ? 2 : 1,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.w700,
                    color: accent && focused
                        ? nightColors.bgDeep
                        : nightColors.text,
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
