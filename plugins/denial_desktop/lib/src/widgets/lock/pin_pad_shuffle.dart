import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/pin_pad_order.dart';

/// Keeps the order of a PIN pad's digits, and says when it changes.
///
/// It changes only while the pad is empty: as the pad is built, as it comes
/// back, as the screen goes dark, and after typed digits were refused or
/// cleared. A PIN is always finished in the order it was begun in. With the
/// setting off the order is [PinPadOrder.plain] and nothing here changes
/// anything.
mixin PinPadShuffle<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  PinPadOrder _pinPadOrder = PinPadOrder.plain;
  late final AppLifecycleListener _pinPadScreen;

  PinPadOrder get pinPadOrder => _pinPadOrder;

  /// Whether the digits keep their places: some are typed or being checked,
  /// or the pad is on its way out and comes back in a new order anyway.
  @protected
  bool get pinPadHeld;

  /// Drops what is typed, but not a PIN that is being checked.
  @protected
  void dropPinPadDigits();

  @override
  void initState() {
    super.initState();
    _pinPadOrder = _nextPinPadOrder();
    // deniald hides Flutter while every output is off. The new order is then
    // there before the screen lights up again.
    _pinPadScreen = AppLifecycleListener(onHide: hidePinPad);
  }

  @override
  void dispose() {
    _pinPadScreen.dispose();
    super.dispose();
  }

  PinPadOrder _nextPinPadOrder() => _pinPadOrder.renew(
    shuffled: ref.read(pinPadShuffledProvider),
    random: ref.read(pinPadRandomProvider),
  );

  /// A new order, unless the pad holds the one it has.
  @protected
  void renewPinPad() {
    if (!mounted || pinPadHeld) return;
    final next = _nextPinPadOrder();
    if (identical(next, _pinPadOrder)) return;
    setState(() => _pinPadOrder = next);
  }

  /// The pad is out of sight. It comes back empty when it shuffles: digits
  /// begun before would stand under a new order.
  @protected
  void hidePinPad() {
    if (ref.read(pinPadShuffledProvider)) dropPinPadDigits();
    renewPinPad();
  }
}
