import 'package:material_ui/material_ui.dart';

import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/tokens.dart';

import '../home_drawer_places.dart';

/// One place a search in the drawer found, as a row under the apps. White on
/// the drawer's dark, as the apps' names are.
class HomeDrawerPlaceRow extends StatelessWidget {
  const HomeDrawerPlaceRow({
    super.key,
    required this.place,
    required this.onOpen,
  });

  static const double height = 72;
  static const double _iconExtent = 44;

  final DrawerPlace place;

  /// With the icon's place on the screen, in global coordinates.
  final void Function(DrawerPlace place, Rect? from) onOpen;

  void _open(BuildContext context) {
    final box = context.findRenderObject();
    Rect? from;
    if (box is RenderBox && box.hasSize) {
      final icon =
          Offset(0, (height - _iconExtent) / 2) &
          const Size.square(_iconExtent);
      from = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Directionality.of(context) == TextDirection.rtl
            ? icon.translate(box.size.width - _iconExtent, 0)
            : icon,
      );
    }
    onOpen(place, from);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${place.title}, ${place.detail}',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () => _open(context),
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: ShellMediaColors.lightForeground.withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: context.shellTheme.borderRadius(14),
                ),
                child: SizedBox.square(
                  dimension: _iconExtent,
                  child: Icon(
                    place.icon,
                    size: 26,
                    color: ShellMediaColors.lightForeground,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ShellText.base.copyWith(
                        color: ShellMediaColors.lightForeground,
                        fontSize: 19,
                      ),
                    ),
                    Text(
                      place.detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ShellText.base.copyWith(
                        color: ShellMediaColors.lightForegroundSecondary,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
