import 'dart:async';

import 'package:denial_flutter_sdk/models.dart'
    show
        ClipboardHistoryContentKind,
        ClipboardHistoryEntry,
        ClipboardHistorySnapshot,
        DenialKeyboardConfiguration;
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/osk_shape.dart';
import '../../state/phone_desk.dart';
import '../../state/reference_shell_controller.dart';
import '../../state/reference_shell_profile.dart';
import '../input_deck/input_deck_touchpad.dart';
import '../../features/mobile/mobile_selection_overlay_layer.dart'
    show mobileSelectionOverlayVisibleProvider;
import 'osk_layouts.dart';
import 'osk_memory.dart';
import 'shell_osk_panel.dart';

/// Connects [ShellOskPanel] to the compositor bridge, haptics, active layout,
/// predictions, glide typing, clipboard quick-paste, and fcitx5 input methods.
///
/// Shared by both the slide-in edge sheet and the input-deck keyboard so both
/// presentations behave identically and differ only in layout and chrome.
class ShellOskHost extends ConsumerStatefulWidget {
  const ShellOskHost({
    super.key,
    this.presentation = ShellOskPresentation.sheet,
    this.bridge,
    this.shortcuts = false,
    this.onShortcutsChanged,
    this.onStripDragStart,
    this.onStripDragUpdate,
    this.onStripDragEnd,
    this.onStripDragCancel,
    this.onTyped,
  });

  final ShellOskPresentation presentation;
  final DenialBridge? bridge;
  final bool shortcuts;
  final ValueChanged<bool>? onShortcutsChanged;
  final VoidCallback? onStripDragStart;
  final ValueChanged<double>? onStripDragUpdate;
  final ValueChanged<double>? onStripDragEnd;
  final VoidCallback? onStripDragCancel;

  /// Every key that types, but no shortcut.
  final VoidCallback? onTyped;

  @override
  ConsumerState<ShellOskHost> createState() => _ShellOskHostState();
}

class _ShellOskHostState extends ConsumerState<ShellOskHost> {
  int? _pastedClipboardRevision;

  Timer? _pasteOfferEnd;

  /// The clipboard's entry while the keyboard may offer it, and a rebuild
  /// for when it no longer may.
  ClipboardHistoryEntry? _pasteOffer(ClipboardHistorySnapshot? snapshot) {
    _pasteOfferEnd?.cancel();
    _pasteOfferEnd = null;
    final now = DateTime.now();
    final entry = oskPasteOffer(snapshot, now);
    if (entry != null) {
      _pasteOfferEnd = Timer(
        entry.capturedAt.add(oskPasteOfferAge).difference(now),
        () => setState(() {}),
      );
    }
    return entry;
  }

  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The mobile sheet stays while hidden. A word may have been taken out of
    // the memory since it last showed.
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) ref.read(oskMemoryProvider).refresh();
    _shown = shown;
  }

  @override
  void dispose() {
    _pasteOfferEnd?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DenialBridge activeBridge =
        widget.bridge ?? ref.read(denialBridgeProvider);
    final haptics = ref.read(hapticsServiceProvider);
    // Read now: the keyboard lets go of Super as it closes, after this
    // widget is gone.
    final shell = ref.read(referenceShellProvider.notifier);
    final (vibrate, swipeVibrate, osk) = ref.watch(
      shellSettingsProvider.select(
        (settings) => (
          settings.sound.keyboardVibration,
          settings.sound.swipeVibration,
          settings.osk,
        ),
      ),
    );
    final keyboard =
        ref.watch(
          keyboardConfigurationProvider.select((state) => state.configuration),
        ) ??
        const DenialKeyboardConfiguration.defaults();
    final layout = keyboard.active;
    // In desktop mode the sheet carries the input deck's touchpad, where
    // its split board has the room.
    final desktop =
        widget.presentation == ShellOskPresentation.sheet &&
        ref.watch(effectiveShellPresentationProvider) ==
            ReferenceShellProfile.desktop;
    final touchpadSettings = desktop
        ? ref.watch(
            shellSettingsProvider.select((settings) => settings.inputDeck),
          )
        : null;
    final settingsController = ref.read(shellSettingsProvider.notifier);
    final clipboardSnapshot = ref.watch(
      clipboardHistoryProvider.select((state) => state.snapshot),
    );
    final selectionOverlayVisible = ref.watch(
      mobileSelectionOverlayVisibleProvider,
    );
    final activeClipboard = _pasteOffer(clipboardSnapshot);
    final clipboardRevision = clipboardSnapshot?.revision;
    final clipboardPreview =
        !selectionOverlayVisible &&
            activeClipboard != null &&
            clipboardRevision != _pastedClipboardRevision
        ? activeClipboard.preview.replaceAll(RegExp(r'\s+'), ' ').trim()
        : null;

    final languageKey = OskLanguageKey.of(
      keyboard: keyboard,
      osk: osk,
      nextLayout: activeBridge.nextKeyboardLayout,
      nextLanguage: settingsController.cycleOskPredictionLanguage,
    );

    final shape = ref.watch(oskShapeProvider);
    return ShellOskPanel(
      presentation: widget.presentation,
      layout: oskLetterLayout(layout.layout, layout.variant),
      layoutName: languageKey.name,
      onNextLayout: languageKey.onTap,
      onLanguageKeyHeld: languageKey.onHold,
      onKeyDown: vibrate ? haptics.tick : null,
      onSwipeKey: vibrate && swipeVibrate ? haptics.textureTick : null,
      autocorrect: osk.autocorrect,
      memory: ref.watch(oskMemoryProvider),
      showKeyPopup: osk.keyPopup,
      split: shape.split,
      height: shape.height,
      onKey: (intent) {
        if (!intent.ctrl && !intent.alt) widget.onTyped?.call();
        sendShellOskIntent(activeBridge, intent);
      },
      onSuperChanged: (pressed) {
        shell.noteKeyboardSuper(pressed);
        if (pressed) {
          activeBridge.pressKeyboardKey('Super');
        } else {
          activeBridge.releaseKeyboardKey('Super');
        }
      },
      shortcuts: widget.shortcuts,
      onShortcutsChanged: widget.onShortcutsChanged,
      onStripDragStart: widget.onStripDragStart,
      onStripDragUpdate: widget.onStripDragUpdate,
      onStripDragEnd: widget.onStripDragEnd,
      onStripDragCancel: widget.onStripDragCancel,
      touchpad: touchpadSettings == null
          ? null
          : InputDeckTouchpad(bridge: activeBridge, settings: touchpadSettings),
      textInputState: activeBridge.currentTextInputState,
      textInputStates: activeBridge.textInputStates,
      predictions: activeBridge.textPredictions,
      onPredict: (word) => activeBridge.requestTextPrediction(
        serial: word.serial,
        word: word.word,
        touchX: word.touchX,
        touchY: word.touchY,
        manualCapital: word.manualCapital,
      ),
      onSwipe: (swipe) {
        widget.onTyped?.call();
        activeBridge.requestSwipePrediction(
          serial: swipe.serial,
          x: swipe.x,
          y: swipe.y,
          milliseconds: swipe.milliseconds,
        );
      },
      clipboardPreview: clipboardPreview,
      onPasteClipboard: clipboardPreview == null
          ? null
          : () {
              if (vibrate) haptics.tick();
              activeBridge.sendKeyboardPaste();
              setState(() {
                _pastedClipboardRevision = clipboardRevision;
              });
            },
      inputMethodPanels: activeBridge.inputMethodPanels,
      inputMethodPanel: activeBridge.currentInputMethodPanel,
      onInputMethod: activeBridge.switchInputMethod,
      onCandidate: activeBridge.selectInputMethodCandidate,
      onCandidatePage: (forward) =>
          activeBridge.turnInputMethodPage(forward: forward),
    );
  }
}

/// How long after it was copied the keyboard offers a text.
const oskPasteOfferAge = Duration(minutes: 2);

/// The entry to offer above the keys: text copied a moment ago that a paste
/// types now. The history's newest entry may be another one, with a password
/// in the clipboard or nothing.
ClipboardHistoryEntry? oskPasteOffer(
  ClipboardHistorySnapshot? snapshot,
  DateTime now,
) {
  final activeId = snapshot?.activeId;
  if (snapshot == null || snapshot.locked || activeId == null) return null;
  for (final entry in snapshot.entries) {
    if (entry.id != activeId) continue;
    return entry.kind == ClipboardHistoryContentKind.text &&
            entry.preview.trim().isNotEmpty &&
            now.difference(entry.capturedAt).abs() < oskPasteOfferAge
        ? entry
        : null;
  }
  return null;
}

/// What the keyboard's language key does, and what the space bar says.
///
/// With several layouts a tap switches the letters, whatever the suggestions
/// speak: Denial suggests in two languages before anyone chose them, and the
/// key would otherwise stop switching layouts. Holding it then goes through
/// the suggestion languages. With one layout those have the tap.
@immutable
class OskLanguageKey {
  const OskLanguageKey({this.name, this.onTap, this.onHold});

  factory OskLanguageKey.of({
    required DenialKeyboardConfiguration keyboard,
    required ShellOskSettings osk,
    required VoidCallback nextLayout,
    required VoidCallback nextLanguage,
  }) {
    final languages = osk.canCyclePredictionLanguage;
    if (keyboard.layouts.length > 1) {
      final label = keyboard.active.label;
      return OskLanguageKey(
        // Suggestions in every language chosen are nothing to point out.
        name: osk.resolvedActivePredictionLanguage == null
            ? label
            : '$label \u00b7 ${osk.predictionLanguageLabel}',
        onTap: nextLayout,
        onHold: languages ? nextLanguage : null,
      );
    }
    return languages
        ? OskLanguageKey(name: osk.predictionLanguageLabel, onTap: nextLanguage)
        : const OskLanguageKey();
  }

  final String? name;
  final VoidCallback? onTap;
  final VoidCallback? onHold;
}

void sendShellOskIntent(DenialBridge bridge, ShellOskKeyIntent intent) {
  // Alt is held around the key; Ctrl travels with it. Super is already
  // down: the keyboard holds it between two taps.
  if (intent.alt) bridge.pressKeyboardKey('Alt');
  switch (intent.action) {
    case ShellOskKeyAction.text:
      bridge.sendKeyboardText(intent.text ?? '');
    case ShellOskKeyAction.key:
      bridge.sendKeyboardKey(intent.key ?? '', ctrl: intent.ctrl);
    case ShellOskKeyAction.space:
      if (intent.ctrl || intent.alt || intent.superKey) {
        bridge.sendKeyboardKey(intent.key ?? 'space', ctrl: intent.ctrl);
      } else {
        bridge.sendKeyboardText(' ');
      }
    case ShellOskKeyAction.backspace:
      bridge.sendKeyboardKey(intent.key ?? 'BackSpace', ctrl: intent.ctrl);
    case ShellOskKeyAction.enter:
      bridge.sendKeyboardKey(intent.key ?? 'Return', ctrl: intent.ctrl);
    case ShellOskKeyAction.replace:
      bridge.sendKeyboardReplace(intent.replaced ?? '', intent.text ?? '');
  }
  if (intent.alt) bridge.releaseKeyboardKey('Alt');
}
