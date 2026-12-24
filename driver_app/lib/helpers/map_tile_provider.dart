import 'dart:typed_data';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// High-performance TileProvider for Debre Markos
/// Renders standard OpenStreetMap tiles with zero watermark and no API keys required.
/// Guarantees that city roads, street names, intersections, and landmarks
/// are clearly visible without commercial watermarks.
class DebreMarkosTileProvider implements TileProvider {
  final http.Client _client = http.Client();
  final Map<String, Uint8List> _tileCache = {};

  @override
  Future<Tile> getTile(int x, int y, int? zoom) async {
    if (zoom == null) return TileProvider.noTile;

    final cacheKey = '$zoom/$x/$y';
    if (_tileCache.containsKey(cacheKey)) {
      return Tile(256, 256, _tileCache[cacheKey]!);
    }

    // 1. Primary: OpenStreetMap standard tiles (clean, 100% free)
    try {
      final uri = Uri.parse('https://tile.openstreetmap.org/$zoom/$x/$y.png');
      final response = await _client.get(
        uri,
        headers: {'User-Agent': 'org.debremarkos.smarttaxi'},
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        if (_tileCache.length < 600) {
          _tileCache[cacheKey] = response.bodyBytes;
        }
        return Tile(256, 256, response.bodyBytes);
      }
    } catch (_) {}

    // 2. Fallback: OpenStreetMap Humanitarian (HOT) tiles
    try {
      final uri = Uri.parse('https://a.tile.openstreetmap.fr/hot/$zoom/$x/$y.png');
      final response = await _client.get(
        uri,
        headers: {'User-Agent': 'org.debremarkos.smarttaxi'},
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        if (_tileCache.length < 600) {
          _tileCache[cacheKey] = response.bodyBytes;
        }
        return Tile(256, 256, response.bodyBytes);
      }
    } catch (_) {}

    return TileProvider.noTile;
  }
}
