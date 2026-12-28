import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weatherapp/models/weather_models.dart';
import 'package:weatherapp/services/weather_service.dart';

void main() {
  const city = City(
    name: 'Seoul',
    country: 'South Korea',
    latitude: 37.566,
    longitude: 126.9784,
  );

  test('empty city search does not make a request', () async {
    final service = WeatherService(
      client: MockClient((_) async => throw StateError('unexpected request')),
    );

    expect(await service.searchCities('   '), isEmpty);
    service.close();
  });

  test('forecast skips past hours and preserves missing values', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'api.open-meteo.com');
      return http.Response(
        jsonEncode({
          'timezone': 'Asia/Seoul',
          'current': {
            'time': '2026-08-19T10:00',
            'temperature_2m': 28.4,
            'relative_humidity_2m': 62,
            'apparent_temperature': 30.1,
            'is_day': 1,
            'precipitation': 0,
            'weather_code': 1,
            'wind_speed_10m': 7.2,
          },
          'hourly': {
            'time': [
              '2026-08-19T09:00',
              '2026-08-19T10:00',
              '2026-08-19T11:00',
              '2026-08-19T12:00',
              '2026-08-19T13:00',
            ],
            'temperature_2m': [27.0, 28.4, 29.0, 30.0, 31.0],
            'precipitation_probability': [10, null, 20, 0],
            'weather_code': [2, 1, 1, 1, 2],
          },
          'daily': {
            'time': ['2026-08-19', '2026-08-20', '2026-08-21'],
            'temperature_2m_max': [31.0, 32.0, 30.0],
            'temperature_2m_min': [24.0, 25.0, 23.0],
            'precipitation_probability_max': [20, null, 0],
            'weather_code': [1, 1, 2],
          },
        }),
        200,
      );
    });
    final service = WeatherService(client: client);

    final forecast = await service.fetchForecast(city);

    expect(forecast.timezone, 'Asia/Seoul');
    expect(forecast.current.temperature, 28.4);
    expect(forecast.hourly.first.time.hour, 10);
    // The last hour has no matching entry in the probability array.
    expect(forecast.hourly.map((hour) => hour.precipitationProbability), [
      null,
      20,
      0,
      null,
    ]);
    expect(forecast.daily.first.maxTemperature, 31.0);
    expect(forecast.daily.map((day) => day.precipitationProbability), [
      20,
      null,
      0,
    ]);
    service.close();
  });

  test('missing probability fields leave other forecast data intact', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'current': {'time': '2026-08-19T10:00'},
          'hourly': {
            'time': ['2026-08-19T10:00'],
            'temperature_2m': [28],
            'weather_code': [1],
          },
          'daily': {
            'time': ['2026-08-19'],
            'temperature_2m_max': [31],
            'temperature_2m_min': [24],
            'weather_code': [1],
          },
        }),
        200,
      ),
    );
    final service = WeatherService(client: client);
    addTearDown(service.close);

    final forecast = await service.fetchForecast(city);
    expect(forecast.hourly.single.temperature, 28);
    expect(forecast.hourly.single.precipitationProbability, isNull);
    expect(forecast.daily.single.maxTemperature, 31);
    expect(forecast.daily.single.precipitationProbability, isNull);
  });

  test('non-success responses produce a friendly WeatherException', () async {
    final service = WeatherService(
      client: MockClient((_) async => http.Response('unavailable', 503)),
    );

    await expectLater(
      service.fetchForecast(city),
      throwsA(
        isA<WeatherException>().having(
          (error) => error.message,
          'message',
          contains('날씨 정보를'),
        ),
      ),
    );
    service.close();
  });
}
