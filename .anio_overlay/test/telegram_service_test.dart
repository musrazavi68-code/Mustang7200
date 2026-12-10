import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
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

  test('Telegram posts without date links retain distinct data-post identities', () async {
    SharedPreferences.setMockInitialValues({
      'anio.telegram.channels.v1': ['sample_channel'],
    });
    const htmlBody = '''
      <div class="tgme_widget_message_wrap">
        <div class="tgme_widget_message" data-post="sample_channel/101">
          <div class="tgme_widget_message_text">first post</div>
          <time datetime="2026-12-09T10:00:00+00:00"></time>
        </div>
      </div>
      <div class="tgme_widget_message_wrap">
        <div class="tgme_widget_message" data-post="sample_channel/102">
          <div class="tgme_widget_message_text">second post</div>
          <time datetime="2026-12-09T11:00:00+00:00"></time>
        </div>
      </div>
    ''';
    final service = TelegramService(
      client: MockClient((_) async => http.Response(htmlBody, 200)),
    );

    await service.load();
    await service.refresh();

    expect(service.messages, hasLength(2));
    expect(
      service.messages.map((message) => message.id).toSet(),
      containsAll({
        'https://t.me/sample_channel/101',
        'https://t.me/sample_channel/102',
      }),
    );
    service.dispose();
  });
}
