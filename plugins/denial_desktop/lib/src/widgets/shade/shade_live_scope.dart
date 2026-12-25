import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Propagates whether an enclosing offstage shade or shade page is currently
/// live.
///
/// Descendants backed by [LiveGatedConsumerWidget] (or reading [of] directly)
/// stop calling `ref.watch` when [live] is false so Riverpod immediately drops
/// background provider subscriptions, while returning their previously built
/// widget instance so Flutter keeps Elements, States, and RenderObjects warm
/// under `Offstage` instead of destroying and re-inflating the subtree on
/// every shade open or page swipe.
class ShadeLiveScope extends InheritedWidget {
  const ShadeLiveScope({super.key, required this.live, required super.child});

  final bool live;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShadeLiveScope>()?.live ??
      true;

  @override
  bool updateShouldNotify(ShadeLiveScope oldWidget) => live != oldWidget.live;
}

/// Whether the tiles below are being arranged. A tile then only shows what
/// it is: a tap or a drag is for the grid, and the marks that open more
/// about it are gone.
class ShadeEditScope extends InheritedWidget {
  const ShadeEditScope({
    super.key,
    required this.editing,
    required super.child,
  });

  final bool editing;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShadeEditScope>()?.editing ??
      false;

  @override
  bool updateShouldNotify(ShadeEditScope oldWidget) =>
      editing != oldWidget.editing;
}

/// A [ConsumerWidget] equivalent that gates `ref.watch` subscriptions on
/// [isLive] and the enclosing [ShadeLiveScope], preserving its last built
/// subtree while offstage.
abstract class LiveGatedConsumerWidget extends ConsumerStatefulWidget {
  const LiveGatedConsumerWidget({super.key});

  /// Local liveness flag combined with [ShadeLiveScope.of].
  bool get isLive => true;

  Widget buildLive(BuildContext context, WidgetRef ref);

  @override
  ConsumerState<LiveGatedConsumerWidget> createState() =>
      _LiveGatedConsumerWidgetState();
}

class _LiveGatedConsumerWidgetState
    extends ConsumerState<LiveGatedConsumerWidget> {
  Widget? _frozen;

  @override
  Widget build(BuildContext context) {
    if (!widget.isLive || !ShadeLiveScope.of(context)) {
      return _frozen ?? const SizedBox.shrink();
    }
    return _frozen = widget.buildLive(context, ref);
  }
}
