import 'dart:ffi';
import 'dart:typed_data';

/// The digits of a PIN while it is typed, and while it waits to be sent.
///
/// They sit in one page of their own instead of the Dart heap, where the
/// collector would leave copies behind. The kernel leaves that page out of
/// core dumps, never swaps it out and does not hand it to a child process.
/// Where the page cannot be had, an ordinary buffer takes its place.
class SecretDigits {
  SecretDigits({this.capacity = 8})
    : assert(capacity > 0 && capacity <= _pageBytes) {
    _page = _mapPage();
    _bytes = _page?.asTypedList(capacity) ?? Uint8List(capacity);
  }

  final int capacity;
  Pointer<Uint8>? _page;
  late Uint8List _bytes;
  int _length = 0;

  int get length => _length;
  bool get isEmpty => _length == 0;

  /// Whether the digits have their own page, kept out of core dumps.
  bool get guarded => _page != null;

  /// Where that page starts, for a test to look it up. 0 without one.
  int get address => _page?.address ?? 0;

  void add(int digit) {
    assert(digit >= 0 && digit <= 9);
    if (_length < capacity) _bytes[_length++] = 0x30 + digit;
  }

  void removeLast() {
    if (_length > 0) _bytes[--_length] = 0;
  }

  void clear() {
    _bytes.fillRange(0, _bytes.length, 0);
    _length = 0;
  }

  /// The PIN as the one string a caller sends; the digits are gone from here
  /// before it returns.
  String take() {
    final text = String.fromCharCodes(_bytes, 0, _length);
    clear();
    return text;
  }

  void dispose() {
    clear();
    final page = _page;
    if (page == null) return;
    _page = null;
    _bytes = Uint8List(capacity);
    _libc?.munmap(page.cast(), _pageBytes);
  }

  static const int _pageBytes = 4096;

  static Pointer<Uint8>? _mapPage() {
    final libc = _libc;
    if (libc == null) return null;
    final page = libc.mmap(
      nullptr,
      _pageBytes,
      0x1 | 0x2, // PROT_READ | PROT_WRITE
      0x02 | 0x20, // MAP_PRIVATE | MAP_ANONYMOUS
      -1,
      0,
    );
    if (page.address == -1 || page == nullptr) return null;
    if (libc.madvise(page, _pageBytes, 16) != 0) {
      // MADV_DONTDUMP is what the page is for.
      libc.munmap(page, _pageBytes);
      return null;
    }
    libc.madvise(page, _pageBytes, 18); // MADV_WIPEONFORK
    libc.mlock(page, _pageBytes);
    return page.cast();
  }

  static final _Libc? _libc = _Libc.open();
}

class _Libc {
  _Libc._(DynamicLibrary process)
    : mmap = process
          .lookupFunction<
            Pointer<Void> Function(Pointer<Void>, Size, Int, Int, Int, Long),
            Pointer<Void> Function(Pointer<Void>, int, int, int, int, int)
          >('mmap'),
      munmap = process
          .lookupFunction<
            Int Function(Pointer<Void>, Size),
            int Function(Pointer<Void>, int)
          >('munmap'),
      madvise = process
          .lookupFunction<
            Int Function(Pointer<Void>, Size, Int),
            int Function(Pointer<Void>, int, int)
          >('madvise'),
      mlock = process
          .lookupFunction<
            Int Function(Pointer<Void>, Size),
            int Function(Pointer<Void>, int)
          >('mlock');

  final Pointer<Void> Function(Pointer<Void>, int, int, int, int, int) mmap;
  final int Function(Pointer<Void>, int) munmap;
  final int Function(Pointer<Void>, int, int) madvise;
  final int Function(Pointer<Void>, int) mlock;

  static _Libc? open() {
    try {
      return _Libc._(DynamicLibrary.process());
    } on Object {
      return null;
    }
  }
}
