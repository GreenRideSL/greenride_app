import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Reverse geocoding for ride start/end labels.
/// Results are cached for the current app session to avoid repeat lookups.
class PlaceNameService {
  PlaceNameService({http.Client? client}) : _client = client ?? http.Client();

  static final _cache = <String, String?>{};
  final http.Client _client;

  void close() => _client.close();

  Future<String?> reverse(LatLng point) async {
    final key =
        'v2:${point.latitude.toStringAsFixed(4)},${point.longitude.toStringAsFixed(4)}';
    if (_cache.containsKey(key)) return _cache[key];

    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
      'zoom': '18',
      'addressdetails': '1',
      'namedetails': '1',
    });
    try {
      final response = await _client.get(uri, headers: const {
        'Accept': 'application/json',
        'User-Agent': 'GreenRide/1.0',
      }).timeout(const Duration(seconds: 8));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _cache[key] = null;
        return null;
      }
      final decoded = jsonDecode(response.body);
      final address = decoded is Map ? decoded['address'] : null;
      final name = address is Map
          ? _firstText(address, const [
              'village',
              'hamlet',
              'neighbourhood',
              'suburb',
              'quarter',
              'town',
              'municipality',
              'city_district',
              'city',
              'county',
              'state_district',
            ])
          : null;
      final fallback = name ??
          (decoded is Map && decoded['name'] is String
              ? (decoded['name'] as String).trim()
              : null);
      _cache[key] = fallback;
      return fallback;
    } on Exception {
      _cache[key] = null;
      return null;
    }
  }

  static String? _firstText(Map address, List<String> keys) {
    for (final key in keys) {
      final value = address[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}
