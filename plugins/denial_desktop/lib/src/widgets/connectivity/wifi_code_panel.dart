part of 'wifi_detail_surface.dart';

/// Opens the camera for a network's QR code.
class _WifiCodeButton extends StatelessWidget {
  const _WifiCodeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.shellTheme.accentPalette;
    final mobile = QuickTileDialogGrid.maybeOf(context) != null;
    return CupertinoButton(
      key: const ValueKey('wifi-scan-code'),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.container,
          borderRadius: context.shellTheme.borderRadius(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 22,
              color: palette.onContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.l10n.wifiScanCode,
                style: ShellText.cardTitle.copyWith(
                  color: palette.onContainer,
                  fontSize: mobile ? 16 : 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The camera looking for a network's QR code, until one is joined or it is
/// closed. In the phone dialog it takes the place of the list, as the
/// password prompt does.
class _WifiCodePanel extends ConsumerStatefulWidget {
  const _WifiCodePanel({required this.program, required this.onDone});

  final String program;
  final VoidCallback onDone;

  @override
  ConsumerState<_WifiCodePanel> createState() => _WifiCodePanelState();
}

class _WifiCodePanelState extends ConsumerState<_WifiCodePanel> {
  WifiCodeReader? _reader;
  StreamSubscription<WifiCodeEvent>? _events;
  ui.Image? _picture;
  bool _decoding = false;
  WifiCodeNetwork? _network;
  bool _joining = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final WifiCodeReader reader;
    try {
      reader = await ref.read(wifiCodeStartProvider)(widget.program);
    } on Exception {
      if (mounted) setState(() => _error = context.l10n.wifiCodeNoCamera);
      return;
    }
    if (!mounted) {
      reader.close();
      return;
    }
    _reader = reader;
    _events = reader.events.listen(
      _take,
      onError: (Object _) => _ended(),
      onDone: _ended,
    );
  }

  /// The program stopped by itself, before anything was joined.
  void _ended() {
    if (!mounted) return;
    setState(() {
      _reader = null;
      _network = null;
      _joining = false;
      _error ??= context.l10n.wifiCodeNoCamera;
    });
  }

  void _take(WifiCodeEvent event) {
    switch (event) {
      case WifiCodePicture():
        _show(event);
      case WifiCodeNetwork():
        setState(() {
          _network = event;
          _error = event.joinable
              ? null
              : context.l10n.wifiCodeNotJoinable(event.name);
        });
      case WifiCodeOther():
        setState(() => _error = context.l10n.wifiCodeOther);
      case WifiCodeRefused(:final why):
        setState(() {
          _joining = false;
          _error = context.l10n.wifiCodeRefused(why);
        });
      case WifiCodeCameraFailed(:final why):
        setState(() => _error = why);
      case WifiCodeJoined():
        widget.onDone();
      case WifiCodeTimedOut():
        widget.onDone();
    }
  }

  void _show(WifiCodePicture picture) {
    // One at a time: the newest waits for no older one.
    if (_decoding) return;
    _decoding = true;
    ui.decodeImageFromPixels(
      picture.bgra,
      picture.width,
      picture.height,
      ui.PixelFormat.bgra8888,
      (image) {
        _decoding = false;
        if (!mounted) {
          image.dispose();
          return;
        }
        final last = _picture;
        setState(() => _picture = image);
        last?.dispose();
      },
    );
  }

  void _join() {
    setState(() {
      _joining = true;
      _error = null;
    });
    _reader?.join();
  }

  void _again() {
    setState(() {
      _network = null;
      _error = null;
    });
    _reader?.again();
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    _reader?.close();
    _picture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.shellTheme;
    final colors = context.shellColors;
    final grid = QuickTileDialogGrid.maybeOf(context);
    final network = _network;
    final gap = grid?.gutter ?? 10;
    return Column(
      key: const ValueKey('wifi-code-panel'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(switch (network) {
          null => l10n.wifiScanCodeHint,
          WifiCodeNetwork(:final name) when _joining => l10n.wifiNamedStatus(
            name,
            l10n.commonConnecting,
          ),
          WifiCodeNetwork(:final name, joinable: true) =>
            l10n.wifiCodeJoinQuestion(name),
          WifiCodeNetwork(:final name) => name,
        }, style: ShellText.cardTitle.copyWith(fontSize: 18)),
        if (network == null) ...[
          SizedBox(height: gap),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: theme.borderRadius(16),
                  child: ColoredBox(
                    color: colors.surfaceContainerHigh,
                    child: _picture == null
                        ? _error == null
                              ? Center(
                                  child: SizedBox.square(
                                    dimension: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.accent,
                                    ),
                                  ),
                                )
                              : null
                        : RawImage(
                            key: const ValueKey('wifi-code-picture'),
                            image: _picture,
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
        if (_error case final error?) ...[
          SizedBox(height: gap),
          Text(
            error,
            style: ShellText.base.copyWith(
              color: colors.performanceBad,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        SizedBox(height: gap),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ConnectionResponseButton(
              label: l10n.commonCancel,
              onPressed: widget.onDone,
            ),
            if (network != null && !_joining) ...[
              SizedBox(width: gap),
              network.joinable
                  ? ConnectionResponseButton(
                      label: l10n.settingsConnect,
                      emphasized: true,
                      onPressed: _join,
                    )
                  : ConnectionResponseButton(
                      label: l10n.wifiScanCodeAgain,
                      emphasized: true,
                      onPressed: _again,
                    ),
            ],
          ],
        ),
      ],
    );
  }
}
