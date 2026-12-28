import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weatherapp/main.dart';
import 'package:weatherapp/widgets/precipitation_chance.dart';

void main() {
  testWidgets(
    'hourly and daily forecasts show unknown, zero and positive chances',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final response = jsonEncode({
        'current': {'time': '2026-08-19T10:00'},
        'hourly': {
          'time': ['2026-08-19T10:00', '2026-08-19T11:00', '2026-08-19T12:00'],
          'temperature_2m': [28, 29, 30],
          'weather_code': [1, 1, 2],
          'precipitation_probability': [null, 0, 30],
        },
        'daily': {
          'time': ['2026-08-19', '2026-08-20', '2026-08-21'],
          'temperature_2m_max': [31, 32, 30],
          'temperature_2m_min': [24, 25, 23],
          'weather_code': [1, 1, 2],
          'precipitation_probability_max': [0, null, 40],
        },
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(const WeatherApp());
        await tester.pumpAndSettle();
      }, () => MockClient((_) async => http.Response(response, 200)));

      final chances = find.descendant(
        of: find.byType(PrecipitationChance),
        matching: find.byType(Text),
      );
      expect(tester.widgetList<Text>(chances).map((text) => text.data), [
        '정보 없음', '0%', '30%', // Hourly
        '0%', '정보 없음', '40%', // Daily
      ]);
    },
  );
}
