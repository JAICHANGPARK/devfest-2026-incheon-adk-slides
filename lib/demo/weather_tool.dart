import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Maps WMO weather interpretation codes from Open-Meteo into concise Korean labels.
String describeWmoWeatherCode(int code) {
  if (code == 0) return '맑음';
  if (code <= 2) return '구름 조금';
  if (code == 3) return '흐림';
  if (code == 45 || code == 48) return '안개';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return '비';
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return '눈';
  if (code >= 95) return '뇌우';
  return '겨울 흐림';
}

/// Fetches live weather for Incheon Songdo via Open-Meteo (no API key needed)
/// and falls back cleanly to deterministic December winter weather when offline.
Future<Map<String, Object?>> fetchIncheonWeather({
  String city = '인천 송도',
  bool allowNetwork = true,
  Duration timeout = const Duration(seconds: 4),
}) async {
  final normalizedCity = city.trim().isEmpty ? '인천 송도' : city.trim();
  if (allowNetwork) {
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', <String, String>{
        'latitude': '37.3861',
        'longitude': '126.6442',
        'current': 'temperature_2m,weather_code',
        'timezone': 'Asia/Seoul',
      });
      final res = await http.get(uri).timeout(timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body) as Map<String, Object?>;
        final current = decoded['current'] as Map<String, Object?>?;
        final tempNum = current?['temperature_2m'] as num?;
        final codeNum = current?['weather_code'] as num?;
        if (tempNum != null) {
          return <String, Object?>{
            'location': normalizedCity,
            'tempC': tempNum.round(),
            'sky': describeWmoWeatherCode((codeNum ?? 0).toInt()),
            'source': 'open_meteo_live',
          };
        }
      }
    } catch (_) {
      // Fall back to deterministic winter weather when offline or timed out.
    }
  }
  return <String, Object?>{
    'location': normalizedCity,
    'tempC': 1,
    'sky': '맑고 쌀쌀함 (겨울)',
    'source': 'offline_fallback',
  };
}
