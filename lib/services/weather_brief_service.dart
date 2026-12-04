import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WeatherBrief {
  final double tempC;
  final String condition;
  final String sunsetHm;
  final DateTime fetchedAt;

  const WeatherBrief({
    required this.tempC,
    required this.condition,
    required this.sunsetHm,
    required this.fetchedAt,
  });

  String get displayLine =>
      '${tempC.round()}°C · $condition · Sunset $sunsetHm';
}

/// Lightweight 30-minute cached weather + sunset brief via keyless Open-Meteo.
class WeatherBriefService {
  WeatherBriefService._internal();
  static final WeatherBriefService _instance = WeatherBriefService._internal();
  factory WeatherBriefService() => _instance;

  static const String _cacheKey = 'pref_weather_brief_cache_v1';
  final ValueNotifier<WeatherBrief?> briefNotifier =
      ValueNotifier<WeatherBrief?>(null);
  bool _inFlight = false;

  static String _describeWmoCode(int code) {
    if (code == 0) return 'Clear';
    if (code <= 3) return 'Partly cloudy';
    if (code <= 48) return 'Misty';
    if (code <= 67) return 'Light rain';
    if (code <= 77) return 'Snow';
    if (code <= 82) return 'Showers';
    return 'Stormy';
  }

  Future<WeatherBrief?> loadOrFetch({
    required double lat,
    required double lng,
    http.Client? client,
  }) async {
    final now = DateTime.now();
    final existing = briefNotifier.value;
    if (existing != null && now.difference(existing.fetchedAt).inMinutes < 30) {
      return existing;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final fetchedAt = DateTime.tryParse(
          decoded['fetched_at'] as String? ?? '',
        );
        if (fetchedAt != null && now.difference(fetchedAt).inMinutes < 30) {
          final cached = WeatherBrief(
            tempC: (decoded['temp_c'] as num).toDouble(),
            condition: decoded['condition'] as String? ?? 'Clear',
            sunsetHm: decoded['sunset_hm'] as String? ?? '--:--',
            fetchedAt: fetchedAt,
          );
          briefNotifier.value = cached;
          return cached;
        }
      }
    } catch (_) {}

    if (_inFlight) return briefNotifier.value;
    _inFlight = true;
    final httpClient = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(3),
        'longitude': lng.toStringAsFixed(3),
        'current': 'temperature_2m,weather_code',
        'daily': 'sunset',
        'timezone': 'auto',
        'forecast_days': '1',
      });
      final res = await httpClient
          .get(uri)
          .timeout(const Duration(milliseconds: 2500));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final current = data['current'] as Map<String, dynamic>?;
        final daily = data['daily'] as Map<String, dynamic>?;
        final sunsets = daily?['sunset'] as List<dynamic>?;
        if (current != null) {
          final temp = (current['temperature_2m'] as num?)?.toDouble() ?? 22.0;
          final code = (current['weather_code'] as num?)?.toInt() ?? 0;
          String sunsetHm = '--:--';
          if (sunsets != null && sunsets.isNotEmpty) {
            final iso = sunsets.first.toString();
            final tIdx = iso.indexOf('T');
            if (tIdx != -1 && iso.length >= tIdx + 6) {
              sunsetHm = iso.substring(tIdx + 1, tIdx + 6);
            }
          }
          final brief = WeatherBrief(
            tempC: temp,
            condition: _describeWmoCode(code),
            sunsetHm: sunsetHm,
            fetchedAt: now,
          );
          briefNotifier.value = brief;
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(
              _cacheKey,
              jsonEncode({
                'temp_c': brief.tempC,
                'condition': brief.condition,
                'sunset_hm': brief.sunsetHm,
                'fetched_at': now.toIso8601String(),
              }),
            );
          } catch (_) {}
          return brief;
        }
      }
    } catch (_) {
      // Offline or test sandbox: stay quiet with null.
    } finally {
      _inFlight = false;
      if (shouldClose) httpClient.close();
    }
    return briefNotifier.value;
  }
}
