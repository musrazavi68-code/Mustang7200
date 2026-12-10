import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TelegramMessage {
  final String channel;
  final String id;
  final String text;
  final String? image;
  final DateTime time;

  const TelegramMessage({
    required this.channel,
    required this.id,
    required this.text,
    required this.time,
    this.image,
  });

  Map<String, Object?> toJson() => {
        'channel': channel,
        'id': id,
        'text': text,
        'image': image,
        'time': time.toIso8601String(),
      };

  factory TelegramMessage.fromJson(Map<String, dynamic> json) {
    return TelegramMessage(
      channel: json['channel'] as String? ?? '',
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      image: json['image'] as String?,
      time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class TelegramService extends ChangeNotifier {
  TelegramService({http.Client? client}) : _client = client ?? http.Client();

  static const _channelsKey = 'anio.telegram.channels.v1';
  static const _messagesKey = 'anio.telegram.messages.v1';
  final http.Client _client;
  List<String> channels = [];
  List<TelegramMessage> messages = [];
  bool refreshing = false;
  bool _loaded = false;

  Future<void> load() => _loadCache();

  Future<void> _loadCache() async {
    if (_loaded) return;
    // Mark loaded only after storage succeeds, so a transient storage error
    // does not permanently disable future cache-loading attempts.
    final prefs = await SharedPreferences.getInstance();
    channels = prefs.getStringList(_channelsKey) ?? [];
    final raw = prefs.getString(_messagesKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          messages = [
            for (final item in decoded)
              if (item is Map)
                TelegramMessage.fromJson(Map<String, dynamic>.from(item)),
          ];
        }
      } catch (_) {
        messages = [];
      }
    }
    _loaded = true;
  }

  String? _normalizeChannel(String raw) {
    var value = raw.trim();
    if (value.startsWith('https://t.me/')) {
      value = value.substring('https://t.me/'.length);
    } else if (value.startsWith('http://t.me/')) {
      value = value.substring('http://t.me/'.length);
    } else if (value.startsWith('t.me/')) {
      value = value.substring('t.me/'.length);
    }
    value = value.replaceFirst(RegExp(r'^@'), '').split('/').first.trim();
    if (!RegExp(r'^[A-Za-z0-9_]{5,64}$').hasMatch(value)) return null;
    return value;
  }

  Future<void> addChannel(String raw) async {
    await _loadCache();
    final channel = _normalizeChannel(raw);
    if (channel == null) return;
    if (!channels.contains(channel)) channels = [...channels, channel];
    await _save();
    notifyListeners();
    await refresh();
  }

  Future<void> removeChannel(String channel) async {
    await _loadCache();
    channels = channels.where((item) => item != channel).toList();
    messages = messages.where((item) => item.channel != channel).toList();
    await _save();
    notifyListeners();
  }

  Future<void> refresh() async {
    await _loadCache();
    if (refreshing || channels.isEmpty) return;
    refreshing = true;
    notifyListeners();
    try {
      final collected = <TelegramMessage>[];
      for (final channel in channels) {
        try {
          final uri = Uri.https('t.me', '/s/$channel');
          final response = await _client.get(uri, headers: const {
            'User-Agent': 'Mozilla/5.0 (compatible; ANIO/1.0)',
            'Accept': 'text/html,application/xhtml+xml',
          }).timeout(const Duration(seconds: 15));
          if (response.statusCode != 200) continue;
          final document = html.parse(utf8.decode(response.bodyBytes));
          for (final node in document.querySelectorAll('.tgme_widget_message_wrap')) {
            final text = node.querySelector('.tgme_widget_message_text')?.text.trim() ?? '';
            final dateNode = node.querySelector('time');
            final time = DateTime.tryParse(dateNode?.attributes['datetime'] ?? '') ??
                DateTime.now();
            final href = node.querySelector('a.tgme_widget_message_date')?.attributes['href'];
            final postId = node.querySelector('.tgme_widget_message')?.attributes['data-post'];
            final imageNode = node.querySelector('.tgme_widget_message_photo_wrap, .tgme_widget_message_video_thumb');
            final style = imageNode?.attributes['style'] ?? '';
            final imageMatch = RegExp(r'''url\(['"]?(.*?)['"]?\)''').firstMatch(style);
            final image = imageMatch?.group(1);
            if (text.isEmpty && image == null) continue;

            // Telegram normally exposes a permalink; data-post is a stable
            // fallback. Never collapse multiple posts onto the channel URL.
            final parsedHref = Uri.tryParse(href ?? '');
            final safeHref = parsedHref != null &&
                    parsedHref.scheme == 'https' &&
                    parsedHref.host == 't.me' &&
                    parsedHref.pathSegments.length >= 2
                ? parsedHref.toString()
                : null;
            final stablePostId = postId != null &&
                    RegExp('^' + RegExp.escape(channel) + r'/\d+$').hasMatch(postId)
                ? 'https://t.me/$postId'
                : null;
            final messageId = safeHref ?? stablePostId;
            if (messageId == null) {
              // A message without a stable identity cannot be safely merged
              // with the offline cache; skip it rather than overwrite others.
              continue;
            }
            collected.add(TelegramMessage(
              channel: channel,
              id: messageId,
              text: text,
              image: image,
              time: time,
            ));
          }
        } catch (_) {
          // Keep cached messages when a public channel is temporarily unavailable.
        }
      }
      final merged = <String, TelegramMessage>{};
      for (final item in [...messages, ...collected]) {
        merged[item.id] = item;
      }
      messages = merged.values.toList()
        ..sort((a, b) => b.time.compareTo(a.time));
      if (messages.length > 300) messages = messages.take(300).toList();
      await _save();
    } finally {
      // Always release the refresh state and repaint, even if persistence fails.
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_channelsKey, channels);
    await prefs.setString(
      _messagesKey,
      jsonEncode(messages.map((item) => item.toJson()).toList()),
    );
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}

final telegramService = TelegramService();
