import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/tokens.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'osk_emoji.dart';

/// The emoji layer over the keyboard's bottom row: a tab for the emoji typed
/// last and one for each group, and under them the open tab's emoji.
class OskEmojiBoard extends StatefulWidget {
  const OskEmojiBoard({
    super.key,
    required this.recent,
    required this.onEmoji,
    this.onTab,
  });

  /// The emoji typed last, newest first. Read as its tab opens: an emoji
  /// must not move while the user taps it a second time.
  final List<String> Function() recent;
  final ValueChanged<String> onEmoji;
  final VoidCallback? onTab;

  @override
  State<OskEmojiBoard> createState() => _OskEmojiBoardState();
}

class _OskEmojiBoardState extends State<OskEmojiBoard> {
  static const _tabHeight = 40.0;
  static const _cell = 50.0;

  /// Null for the emoji typed last.
  OskEmojiGroup? _group;
  late List<String> _emoji;

  @override
  void initState() {
    super.initState();
    _show(widget.recent().isEmpty ? OskEmojiGroup.smileys : null);
  }

  void _show(OskEmojiGroup? group) {
    _group = group;
    _emoji = group?.emoji ?? widget.recent();
  }

  static IconData _icon(OskEmojiGroup? group) => switch (group) {
    null => Icons.history_rounded,
    OskEmojiGroup.smileys => Icons.emoji_emotions_rounded,
    OskEmojiGroup.people => Icons.emoji_people_rounded,
    OskEmojiGroup.nature => Icons.pets_rounded,
    OskEmojiGroup.food => Icons.restaurant_rounded,
    OskEmojiGroup.travel => Icons.directions_car_rounded,
    OskEmojiGroup.activities => Icons.sports_soccer_rounded,
    OskEmojiGroup.objects => Icons.lightbulb_rounded,
    OskEmojiGroup.symbols => Icons.emoji_symbols_rounded,
    OskEmojiGroup.flags => Icons.flag_rounded,
  };

  static String _label(OskEmojiGroup? group, AppLocalizations l10n) =>
      switch (group) {
        null => l10n.oskEmojiRecent,
        OskEmojiGroup.smileys => l10n.oskEmojiSmileys,
        OskEmojiGroup.people => l10n.oskEmojiPeople,
        OskEmojiGroup.nature => l10n.oskEmojiNature,
        OskEmojiGroup.food => l10n.oskEmojiFood,
        OskEmojiGroup.travel => l10n.oskEmojiTravel,
        OskEmojiGroup.activities => l10n.oskEmojiActivities,
        OskEmojiGroup.objects => l10n.oskEmojiObjects,
        OskEmojiGroup.symbols => l10n.oskEmojiSymbols,
        OskEmojiGroup.flags => l10n.oskEmojiFlags,
      };

  @override
  Widget build(BuildContext context) {
    final accent = context.shellTheme.accentPalette;
    final colors = context.shellColors;
    final l10n = context.l10n;
    return Column(
      children: [
        SizedBox(
          height: _tabHeight,
          child: Row(
            children: [
              for (final group in <OskEmojiGroup?>[
                null,
                ...OskEmojiGroup.values,
              ])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: group == _group,
                    label: _label(group, l10n),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.onTab?.call();
                        setState(() => _show(group));
                      },
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: group == _group ? accent.container : null,
                            borderRadius: context.shellTheme.borderRadius(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(
                              _icon(group),
                              size: 24,
                              color: group == _group
                                  ? accent.onContainer
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _emoji.isEmpty
              ? Center(
                  child: Text(
                    l10n.oskEmojiNoneYet,
                    textAlign: TextAlign.center,
                    style: ShellText.cardTitle.copyWith(
                      color: colors.textSecondary,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              : GridView.builder(
                  // Each tab starts at its top.
                  key: ValueKey(_group),
                  padding: EdgeInsets.zero,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _cell,
                    mainAxisExtent: _cell,
                  ),
                  itemCount: _emoji.length,
                  itemBuilder: (context, index) => Semantics(
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onEmoji(_emoji[index]),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _emoji[index],
                            softWrap: false,
                            style: ShellText.cardTitle.copyWith(
                              color: colors.panelText,
                              // The text fonts draw some of them in black.
                              fontFamily: 'Noto Color Emoji',
                              fontSize: 31,
                              fontWeight: FontWeight.w400,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
