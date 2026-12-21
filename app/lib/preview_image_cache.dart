import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

/// Keeps compressed, actually resized previews, rather than relying on a web
/// decoder to honor cacheWidth. Only one conversion is requested at a time.
class PreviewImageCache {
  PreviewImageCache({
    required this.optimize,
    this.maxBytes = 8 * 1024 * 1024,
    this.maxEntries = 96,
  });

  final Future<Uint8List> Function(Uint8List) optimize;
  final int maxBytes;
  final int maxEntries;
  final _ready = LinkedHashMap<String, Uint8List>();
  final _pending = <String, Future<Uint8List>>{};
  Future<void> _tail = Future.value();
  int _bytes = 0;

  Future<Uint8List> load(String source) {
    final hit = _ready.remove(source);
    if (hit != null) {
      _ready[source] = hit;
      return Future.value(hit);
    }
    final running = _pending[source];
    if (running != null) return running;
    final result = Completer<Uint8List>();
    _pending[source] = result.future;
    _tail = _tail.then((_) async {
      try {
        final comma = source.indexOf(',');
        if (!source.startsWith('data:image/') || comma < 0) {
          throw const FormatException('Ungültiges Bild');
        }
        final bytes = await optimize(base64Decode(source.substring(comma + 1)));
        if (bytes.isEmpty) throw const FormatException('Leere Bildvorschau');
        if (bytes.length <= maxBytes && maxEntries > 0) {
          while (_ready.isNotEmpty &&
              (_bytes + bytes.length > maxBytes ||
                  _ready.length >= maxEntries)) {
            _bytes -= _ready.remove(_ready.keys.first)!.length;
          }
          _ready[source] = bytes;
          _bytes += bytes.length;
        }
        _pending.remove(source);
        result.complete(bytes);
      } catch (error, stack) {
        _pending.remove(source);
        result.completeError(error, stack);
      }
    });
    return result.future;
  }
}
