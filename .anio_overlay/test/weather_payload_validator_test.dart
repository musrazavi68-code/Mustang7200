import 'package:flutter_test/flutter_test.dart';
import '../lib/features/extra/weather_payload_validator.dart';

Map<String, dynamic> validPayload() => {
      'current': <String, dynamic>{
        'temperature_2m': 18,
        'apparent_temperature': 17,
        'relative_humidity_2m': 55,
        'wind_speed_10m': 8,
        'precipitation': 0,
      },
      'hourly': <String, dynamic>{
        'time': ['2026-12-10T10:00', '2026-12-10T11:00'],
        'temperature_2m': [18, 19],
        'precipitation_probability': [0, 10],
      },
      'daily': <String, dynamic>{
        'time': ['2026-12-10', '2026-12-11'],
        'temperature_2m_min': [9, 10],
        'temperature_2m_max': [20, 21],
        'precipitation_probability_max': [5, 20],
      },
    };

void main() {
  group('isValidOpenMeteoPayload', () {
    test('accepts a complete forecast with matching array lengths', () {
      expect(isValidOpenMeteoPayload(validPayload()), isTrue);
    });

    test('rejects missing sections and non-numeric current values', () {
      expect(isValidOpenMeteoPayload(null), isFalse);
      expect(isValidOpenMeteoPayload({'current': {}, 'hourly': {}, 'daily': {}}), isFalse);
      final payload = validPayload();
      (payload['current'] as Map)['temperature_2m'] = 'warm';
      expect(isValidOpenMeteoPayload(payload), isFalse);
    });

    test('rejects mismatched hourly and daily arrays', () {
      final payload = validPayload();
      (payload['hourly'] as Map)['temperature_2m'] = [18];
      expect(isValidOpenMeteoPayload(payload), isFalse);

      final daily = validPayload();
      (daily['daily'] as Map)['temperature_2m_max'] = [20];
      expect(isValidOpenMeteoPayload(daily), isFalse);
    });

    test('rejects malformed timestamps and non-numeric forecast values', () {
      final payload = validPayload();
      (payload['hourly'] as Map)['time'] = ['bad'];
      expect(isValidOpenMeteoPayload(payload), isFalse);

      final invalidHourlyDate = validPayload();
      (invalidHourlyDate['hourly'] as Map)['time'] = ['not-a-real-date'];
      expect(isValidOpenMeteoPayload(invalidHourlyDate), isFalse);

      final invalidDailyDate = validPayload();
      (invalidDailyDate['daily'] as Map)['time'] = ['2026-99-99'];
      expect(isValidOpenMeteoPayload(invalidDailyDate), isFalse);

      final daily = validPayload();
      (daily['daily'] as Map)['temperature_2m_min'] = ['cold', 10];
      expect(isValidOpenMeteoPayload(daily), isFalse);
    });
  });
}
