import 'package:flutter/material.dart';

import '../strings.dart';
import 'theme.dart';

class MenuAction {
  const MenuAction(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;
}

/// Start opens one controller-first menu, so all the power features stay
/// reachable without claiming another physical button.
class MenuSheet extends StatelessWidget {
  const MenuSheet({
    super.key,
    required this.l10n,
    required this.scale,
    required this.actions,
  });

  final L10n l10n;
  final double scale;
  final List<MenuAction> actions;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: nightColors.bgDeep.withValues(alpha: 0.94),
      child: Center(
        child: LayoutBuilder(builder: (context, constraints) {
          final width = (constraints.maxWidth - 24 * scale)
              .clamp(180.0, 460 * scale);
          final columns = width >= 420 * scale ? 2 : 1;
          final rows = (actions.length / columns).ceil();
          final gridHeight = rows * 40 * scale;
          final height = (70 * scale + gridHeight)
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
                    Icon(Icons.menu, size: 18 * scale, color: nightColors.accent),
                    SizedBox(width: 6 * scale),
                    Expanded(
                      child: Text(
                        l10n.menuTitle,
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
                          (width - 28 * scale) / columns / (34 * scale),
                      crossAxisSpacing: 6 * scale,
                      mainAxisSpacing: 6 * scale,
                      children: [
                        for (var i = 0; i < actions.length; i++)
                          _MenuButton(
                            label: actions[i].label,
                            scale: scale,
                            autofocus: i == 0,
                            onTap: actions[i].onTap,
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 6 * scale),
                Text(
                  l10n.menuHint,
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
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.scale,
    required this.autofocus,
    required this.onTap,
  });

  final String label;
  final double scale;
  final bool autofocus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: autofocus,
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
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11 * scale, color: nightColors.text),
              ),
            ),
          ),
        );
      }),
    );
  }
}
