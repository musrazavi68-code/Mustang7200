import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anio/features/telegram/telegram_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('failed channel requests retain cache and release refresh state', () async {
    SharedPreferences.setMockInitialValues({
      'anio.telegram.channels.v1': ['sample_channel'],
      'anio.telegram.messages.v1': jsonEncode([
        {
          'channel': 'sample_channel',
          'id': 'https://t.me/sample_channel/1',
          'text': 'cached message',
          'image': null,
          'time': '2026-12-01T12:00:00.000',
        }
      ]),
    });

    final service = TelegramService(
      client: MockClient((_) async => throw Exception('offline')),
    );
    await service.load();
    await service.refresh();

    expect(service.refreshing, isFalse);
    expect(service.messages, hasLength(1));
    expect(service.messages.single.text, 'cached message');
    service.dispose();
  });
}
