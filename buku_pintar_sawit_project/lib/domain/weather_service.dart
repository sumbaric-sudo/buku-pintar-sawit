import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WeatherSummary {
  const WeatherSummary({
    required this.rain7DaysMm,
    required this.maxDailyRainMm,
    required this.statusLabel,
    required this.adviceText,
    required this.isWarning,
    required this.isFromCache,
  });

  final double rain7DaysMm;
  final double maxDailyRainMm;
  final String statusLabel;
  final String adviceText;
  final bool isWarning;
  final bool isFromCache;
}

class WeatherGatekeeperService {
  const WeatherGatekeeperService();

  static const _cacheKey = 'cached_weather_7d_v1';

  Future<WeatherSummary> fetch7DayForecast({
    required double lat,
    required double lng,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=${lat.toStringAsFixed(4)}'
        '&longitude=${lng.toStringAsFixed(4)}'
        '&daily=precipitation_sum'
        '&timezone=Asia%2FJakarta'
        '&forecast_days=7',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        await prefs.setString(_cacheKey, response.body);
        return _parseBody(response.body, isFromCache: false);
      }
    } catch (_) {
      // Fallback ke cache lokal saat offline di kebun
    }

    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      return _parseBody(cached, isFromCache: true);
    }

    return const WeatherSummary(
      rain7DaysMm: 0,
      maxDailyRainMm: 0,
      statusLabel: 'Mode Offline Kebun',
      adviceText:
          'Data cuaca akan diperbarui otomatis saat HP kembali mendapat sinyal internet.',
      isWarning: false,
      isFromCache: true,
    );
  }

  WeatherSummary _parseBody(String body, {required bool isFromCache}) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>? ?? {};
    final precipList = (daily['precipitation_sum'] as List<dynamic>? ?? [])
        .map((e) => (e as num?)?.toDouble() ?? 0.0)
        .toList();

    final total7d = precipList.fold<double>(0.0, (a, b) => a + b);
    final maxDaily = precipList.isEmpty
        ? 0.0
        : precipList.reduce((a, b) => a > b ? a : b);

    if (maxDaily >= 35.0 || total7d >= 120.0) {
      return WeatherSummary(
        rain7DaysMm: total7d,
        maxDailyRainMm: maxDaily,
        statusLabel: 'Hujan Lebat (${total7d.toStringAsFixed(0)} mm / 7 hari)',
        adviceText:
            'TUNDA penaburan Urea & penyemprotan herbisida saat hujan deras (risiko pencucian hara tinggi).',
        isWarning: true,
        isFromCache: isFromCache,
      );
    }

    if (total7d < 15.0) {
      return WeatherSummary(
        rain7DaysMm: total7d,
        maxDailyRainMm: maxDaily,
        statusLabel: 'Cenderung Kering (${total7d.toStringAsFixed(0)} mm / 7 hari)',
        adviceText:
            'Tanah berisiko kering; utamakan pupuk saat embun pagi dan hindari tabur Urea di siang terik.',
        isWarning: true,
        isFromCache: isFromCache,
      );
    }

    return WeatherSummary(
      rain7DaysMm: total7d,
      maxDailyRainMm: maxDaily,
      statusLabel: 'Cuaca Ideal (${total7d.toStringAsFixed(0)} mm / 7 hari)',
      adviceText:
          'Kelembapan tanah mendukung pemupukan dan kegiatan panen normal.',
      isWarning: false,
      isFromCache: isFromCache,
    );
  }
}
