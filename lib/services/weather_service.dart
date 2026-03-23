import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperature,
    required this.iconCode,
    required this.description,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.locationImageUrl,
    required this.capturedAt,
  });

  final double temperature;
  final String iconCode;
  final String description;
  final String city;
  final double latitude;
  final double longitude;
  final String locationImageUrl;
  final DateTime capturedAt;

  String get iconUrl => 'https://openweathermap.org/img/wn/$iconCode@2x.png';

  Map<String, dynamic> toMap() {
    return {
      'temperature': temperature,
      'iconCode': iconCode,
      'description': description,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'locationImageUrl': locationImageUrl,
      'capturedAt': capturedAt.toIso8601String(),
      'iconUrl': iconUrl,
    };
  }
}

class WeatherService {
  WeatherService._();

  static final WeatherService instance = WeatherService._();

  static const String _apiKey = String.fromEnvironment(
    'OPENWEATHER_API_KEY',
    defaultValue: '1261437af9b5e1c9d7d4b1311e9759fb',
  );
  static const Duration _weatherTimeout = Duration(seconds: 4);
  static const double _fallbackLatitude = 10.8231;
  static const double _fallbackLongitude = 106.6297;

  Future<WeatherSnapshot?> tryFetchCurrentWeather() async {
    try {
      return await fetchCurrentWeather();
    } catch (_) {
      return null;
    }
  }

  Future<WeatherSnapshot> fetchCurrentWeather() async {
    if (_apiKey.isEmpty) {
      throw StateError(
        'Thiếu OPENWEATHER_API_KEY. Cập nhật trong weather_service.dart hoặc '
        'chạy app với --dart-define=OPENWEATHER_API_KEY=...',
      );
    }

    final coordinates = await _resolveCoordinates();
    final uri = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather'
      '?lat=${coordinates.latitude}&lon=${coordinates.longitude}'
      '&appid=$_apiKey&units=metric&lang=vi',
    );

    final response = await http.get(uri).timeout(_weatherTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('OpenWeather API lỗi: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final weatherList = (data['weather'] as List<dynamic>? ?? <dynamic>[]);
    final weatherMap = weatherList.isNotEmpty
        ? weatherList.first as Map<String, dynamic>
        : <String, dynamic>{};
    final main = data['main'] as Map<String, dynamic>? ?? <String, dynamic>{};

    final temp = (main['temp'] as num?)?.toDouble() ?? 0;
    final iconCode = (weatherMap['icon'] ?? '01d').toString();
    final description = (weatherMap['description'] ?? '').toString();
    final city = (data['name'] ?? '').toString();

    return WeatherSnapshot(
      temperature: temp,
      iconCode: iconCode,
      description: description,
      city: city,
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
      locationImageUrl: _buildLocationImageUrl(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
      ),
      capturedAt: DateTime.now(),
    );
  }

  Future<({double latitude, double longitude})> _resolveCoordinates() async {
    try {
      final position = await _getCurrentPosition();
      return (latitude: position.latitude, longitude: position.longitude);
    } catch (_) {
      return (latitude: _fallbackLatitude, longitude: _fallbackLongitude);
    }
  }

  Future<Position> _getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw StateError('Dịch vụ vị trí đang tắt.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError('Ứng dụng chưa được cấp quyền vị trí.');
    }

    final lastKnown = await Geolocator.getLastKnownPosition();

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: _weatherTimeout,
        ),
      );
    } on TimeoutException {
      if (lastKnown != null) {
        return lastKnown;
      }
      rethrow;
    } catch (_) {
      if (lastKnown != null) {
        return lastKnown;
      }
      rethrow;
    }
  }

  String _buildLocationImageUrl({
    required double latitude,
    required double longitude,
  }) {
    return 'https://staticmap.openstreetmap.de/staticmap.php?center=$latitude,$longitude&zoom=14&size=600x320&markers=$latitude,$longitude,red-pushpin';
  }
}
