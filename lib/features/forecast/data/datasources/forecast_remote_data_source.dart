import 'package:http/http.dart' as http;

import '../../../../core/network/json_http.dart';

abstract interface class ForecastRemoteDataSource {
  Future<Map<String, dynamic>> fetchHourly({
    required double latitude,
    required double longitude,
  });
}

class OpenMeteoForecastDataSource implements ForecastRemoteDataSource {
  OpenMeteoForecastDataSource(this._client);

  final http.Client _client;

  @override
  Future<Map<String, dynamic>> fetchHourly({
    required double latitude,
    required double longitude,
  }) {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'hourly': 'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
      'timezone': 'auto',
      'forecast_days': '3',
    });
    return getJson(_client, uri);
  }
}
