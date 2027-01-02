import 'package:flutter/material.dart';

import '../radio_directory.dart';
import '../search_controller.dart';
import '../strings.dart';
import 'on_screen_keyboard.dart';
import 'theme.dart';

/// Offline directory browser: type an English/pinyin keyword, filter by tag,
/// then add a station with A. D-pad focus is provided by GizletInputScope.
class SearchSheet extends StatelessWidget {
  const SearchSheet({
    super.key,
    required this.controller,
    required this.l10n,
    required this.scale,
    required this.onAdd,
    required this.onClose,
    required this.onManual,
    required this.onSettings,
  });

  final StationSearchController controller;
  final L10n l10n;
  final double scale;
  final ValueChanged<DirectoryEntry> onAdd;
  final VoidCallback onClose;
  final VoidCallback onManual;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: nightColors.bgDeep,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final results = controller.results;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              12 * scale,
              8 * scale,
              12 * scale,
              6 * scale,
            ),
            child: LayoutBuilder(builder: (context, constraints) {
              return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.search, size: 18 * scale, color: nightColors.accent),
                    SizedBox(width: 6 * scale),
                    Expanded(
                      child: Text(
                        l10n.searchTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16 * scale,
                          fontWeight: FontWeight.w700,
                          color: nightColors.text,
                        ),
                      ),
                    ),
                    Text(
                      '${results.length} ${l10n.searchResults}',
                      style: TextStyle(fontSize: 10 * scale, color: nightColors.muted),
                    ),
                  ],
                ),
                SizedBox(height: 6 * scale),
                Container(
                  height: 34 * scale,
                  padding: EdgeInsets.symmetric(horizontal: 10 * scale),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: nightColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: nightColors.accent, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${l10n.searchKeyword}: ',
                        style: TextStyle(fontSize: 11 * scale, color: nightColors.muted),
                      ),
                      Expanded(
                        child: Text(
                          controller.query.isEmpty
                              ? l10n.searchPlaceholder
                              : controller.query,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12 * scale,
                            color: controller.query.isEmpty
                                ? nightColors.muted
                                : nightColors.text,
                          ),
                        ),
                      ),
                      Text(
                        controller.region == SearchRegion.keyboard
                            ? l10n.searchTyping
                            : l10n.searchBrowsing,
                        style: TextStyle(fontSize: 10 * scale, color: nightColors.cool),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 5 * scale),
                Row(
                  children: [
                    Text(
                      '${l10n.searchGroup}: ${controller.addGroupLabel}',
                      style: TextStyle(fontSize: 10 * scale, color: nightColors.muted),
                    ),
                    SizedBox(width: 8 * scale),
                    if (controller.groupFilter)
                      Text(
                        l10n.searchFilter,
                        style: TextStyle(fontSize: 10 * scale, color: nightColors.ok),
                      ),
                    const Spacer(),
                    Text(
                      controller.tagLabel,
                      style: TextStyle(fontSize: 10 * scale, color: nightColors.accent),
                    ),
                  ],
                ),
                SizedBox(height: 4 * scale),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _TagChip(
                        label: l10n.searchAll,
                        selected: controller.tag == null,
                        scale: scale,
                        onTap: () => controller.setTag(null),
                      ),
                      SizedBox(width: 4 * scale),
                      for (final tag in RadioDirectory.featuredTags.take(7)) ...[
                        _TagChip(
                          label: tag,
                          selected: controller.tag == tag,
                          scale: scale,
                          onTap: () => controller.setTag(tag),
                        ),
                        SizedBox(width: 4 * scale),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 6 * scale),
                Expanded(
                  flex: 2,
                  child: FocusTraversalGroup(
                    child: results.isEmpty
                        ? Center(
                            child: Text(
                              l10n.searchEmpty,
                              style: TextStyle(
                                fontSize: 12 * scale,
                                color: nightColors.muted,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: results.length,
                            itemBuilder: (context, index) {
                              final entry = results[index];
                              return Padding(
                                padding: EdgeInsets.only(bottom: 4 * scale),
                                child: _ResultTile(
                                  entry: entry,
                                  l10n: l10n,
                                  scale: scale,
                                  added: controller.isAdded(entry.id),
                                  focusNode: index == 0
                                      ? controller.resultsNode
                                      : null,
                                  onTap: () => onAdd(entry),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                SizedBox(height: 6 * scale),
                Flexible(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      child: OnScreenKeyboard(
                        l10n: l10n,
                        scale: scale * 0.78,
                        autofocus: false,
                        firstKeyFocusNode: controller.keyboardNode,
                        onCharacter: controller.type,
                        onBackspace: controller.backspace,
                        onDone: controller.toggleRegion,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 6 * scale),
                Row(
                  children: [
                    Expanded(
                      child: _SheetButton(
                        label: l10n.addStation,
                        scale: scale,
                        onTap: onManual,
                      ),
                    ),
                    SizedBox(width: 5 * scale),
                    Expanded(
                      child: _SheetButton(
                        label: l10n.settingsTitle,
                        scale: scale,
                        onTap: onSettings,
                      ),
                    ),
                    SizedBox(width: 5 * scale),
                    Expanded(
                      child: _SheetButton(
                        label: l10n.cancel,
                        scale: scale,
                        onTap: onClose,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 3 * scale),
                Text(
                  l10n.searchHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9 * scale, color: nightColors.muted),
                ),
              ],
            );
          }),
        );
      },
    ),
  );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.selected,
    required this.scale,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return Material(
          color: focused
              ? nightColors.focus
              : (selected ? nightColors.surfaceRaised : nightColors.surface),
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 24 * scale,
              padding: EdgeInsets.symmetric(horizontal: 8 * scale),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: focused || selected ? nightColors.accent : nightColors.border,
                  width: focused ? 1.5 : 1,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(fontSize: 10 * scale, color: nightColors.text),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.entry,
    required this.l10n,
    required this.scale,
    required this.added,
    required this.onTap,
    this.focusNode,
  });

  final DirectoryEntry entry;
  final L10n l10n;
  final double scale;
  final bool added;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: focusNode,
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return Material(
          color: focused ? nightColors.focus : nightColors.surface,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 42 * scale,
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
                  Icon(
                    added ? Icons.check_circle_outline : Icons.radio_outlined,
                    size: 16 * scale,
                    color: added ? nightColors.ok : nightColors.cool,
                  ),
                  SizedBox(width: 8 * scale),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.name(l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12 * scale,
                            fontWeight: FontWeight.w700,
                            color: nightColors.text,
                          ),
                        ),
                        Text(
                          entry.subtitle(l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9 * scale,
                            color: nightColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    added ? l10n.searchAdded : l10n.searchAdd,
                    style: TextStyle(
                      fontSize: 10 * scale,
                      color: added ? nightColors.ok : nightColors.accent,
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

class _SheetButton extends StatelessWidget {
  const _SheetButton({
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
          color: focused ? nightColors.focus : nightColors.surface,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10 * scale, color: nightColors.text),
              ),
            ),
          ),
        );
      }),
    );
  }
}
