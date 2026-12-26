import 'package:denial_desktop/src/widgets/osk/shell_osk_host.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:test/test.dart';

void main() {
  final copied = DateTime(2026, 12, 26, 12);

  ClipboardHistoryEntry entry(
    int id, {
    ClipboardHistoryContentKind kind = ClipboardHistoryContentKind.text,
  }) => ClipboardHistoryEntry(
    id: id,
    capturedAt: copied,
    byteLength: 4,
    width: 0,
    height: 0,
    origin: ClipboardHistoryOrigin.wayland,
    kind: kind,
    pinned: false,
    active: false,
    preview: 'text $id',
    sourceAppId: '',
    sourceTitle: '',
    mimeTypes: const ['text/plain'],
  );

  ClipboardHistorySnapshot snapshot(
    int? activeId, {
    bool locked = false,
    List<ClipboardHistoryEntry>? entries,
  }) => ClipboardHistorySnapshot(
    revision: 1,
    totalBytes: 8,
    activeId: activeId,
    paused: false,
    locked: locked,
    entries: entries ?? [entry(2), entry(1)],
  );

  final soon = copied.add(const Duration(seconds: 30));

  test('the keyboard offers what a paste types', () {
    expect(oskPasteOffer(snapshot(1), soon)?.id, 1);
    expect(oskPasteOffer(snapshot(2), soon)?.id, 2);
  });

  test('with a password or nothing in the clipboard it offers nothing', () {
    expect(oskPasteOffer(snapshot(null), soon), isNull);
    expect(oskPasteOffer(snapshot(7), soon), isNull);
    expect(oskPasteOffer(snapshot(2, locked: true), soon), isNull);
    expect(oskPasteOffer(null, soon), isNull);
    final image = [entry(2, kind: ClipboardHistoryContentKind.image), entry(1)];
    expect(oskPasteOffer(snapshot(2, entries: image), soon), isNull);
  });

  test('the offer ends after two minutes', () {
    final late = copied.add(oskPasteOfferAge);
    expect(oskPasteOffer(snapshot(2), late), isNull);
    // A clock set back does not bring it back for hours.
    final earlier = copied.subtract(const Duration(hours: 1));
    expect(oskPasteOffer(snapshot(2), earlier), isNull);
  });
}
