import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/util.dart';
import 'telegram_service.dart';

const _baleChannel = 'https://ble.ir/drmoosavi11';

class TelegramPage extends StatefulWidget {
  const TelegramPage({super.key});
  @override
  State<TelegramPage> createState() => _TelegramPageState();
}

class _TelegramPageState extends State<TelegramPage> {
  Timer? _poll;
  String _query = '';
  String? _channel;

  @override
  void initState() {
    super.initState();
    telegramService.refresh();
    _poll = Timer.periodic(const Duration(minutes: 2), (_) {
      if (telegramService.channels.isNotEmpty) telegramService.refresh();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _open(String value) async {
    final uri = Uri.tryParse(value);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _add() async {
    final c = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('افزودن کانال عمومی تلگرام'),
        content: TextField(
          controller: c,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(hintText: '@channel_name یا https://t.me/channel'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('افزودن')),
        ],
      ),
    );
    c.dispose();
    if (value != null && value.isNotEmpty) await telegramService.addChannel(value);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: telegramService,
    builder: (context, _) {
      final messages = telegramService.messages.where((m) =>
        (_channel == null || m.channel == _channel) &&
        (_query.isEmpty || m.text.toLowerCase().contains(_query.toLowerCase()))
      ).toList();
      return Scaffold(
        appBar: AppBar(
          title: const Text('کانال‌های تلگرام'),
          actions: [
            IconButton(tooltip: 'کانال بله', onPressed: () => _open(_baleChannel), icon: const Icon(Icons.send_rounded)),
            IconButton(tooltip: 'بروزرسانی', onPressed: telegramService.refresh, icon: const Icon(Icons.refresh_rounded)),
          ],
        ),
        floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جست‌وجو در پیام‌های ذخیره‌شده', border: OutlineInputBorder(), isDense: true),
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.send_rounded)),
              title: const Text('کانال دکتر موسوی در پیام‌رسان بله'),
              subtitle: const Text('ble.ir/drmoosavi11'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _open(_baleChannel),
            ),
          ),
          SizedBox(height: 48, child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: const Text('همه'), selected: _channel == null, onSelected: (_) => setState(() => _channel = null))),
              for (final channel in telegramService.channels)
                Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: GestureDetector(
                  onLongPress: () => telegramService.removeChannel(channel),
                  child: ChoiceChip(label: Text('@$channel'), selected: _channel == channel, onSelected: (_) => setState(() => _channel = channel)),
                )),
            ],
          )),
          if (telegramService.refreshing) const LinearProgressIndicator(minHeight: 2),
          Expanded(child: RefreshIndicator(
            onRefresh: telegramService.refresh,
            child: messages.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 100),
                  Center(child: Padding(padding: EdgeInsets.all(24), child: Text('هنوز پیامی ذخیره نشده است. با + یک کانال عمومی اضافه کن.', textAlign: TextAlign.center))),
                ])
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      child: InkWell(
                        onTap: () => _open(message.id),
                        child: Padding(padding: const EdgeInsets.all(12), child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('@${message.channel} • ${timeAgo(message.time)}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary)),
                            if (message.image != null) Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: ClipRRect(borderRadius: BorderRadius.circular(10), child: CachedNetworkImage(imageUrl: message.image!, errorWidget: (_, __, ___) => const SizedBox())),
                            ),
                            if (message.text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(message.text, maxLines: 8, overflow: TextOverflow.ellipsis)),
                          ],
                        )),
                      ),
                    );
                  },
                ),
          )),
        ]),
      );
    },
  );
}

class InstagramPage extends StatefulWidget {
  const InstagramPage({super.key});
  @override
  State<InstagramPage> createState() => _InstagramPageState();
}

class _InstagramPageState extends State<InstagramPage> {
  final _profile = TextEditingController();
  String? _savedProfile;

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _open(String value) async {
    var link = value.trim();
    if (link.startsWith('@')) link = 'https://www.instagram.com/${link.substring(1)}';
    if (!link.startsWith('http')) link = 'https://www.instagram.com/$link';
    final uri = Uri.tryParse(link);
    if (uri != null && await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('اینستاگرام و استوری‌ها')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Icon(Icons.camera_alt_rounded, size: 54, color: Color(0xFFE879A9)),
      const SizedBox(height: 12),
      const Text('افزودن پیج اینستاگرام', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19)),
      const SizedBox(height: 10),
      TextField(controller: _profile, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'لینک پیج یا نام کاربری', hintText: 'https://instagram.com/example', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: () {
        if (_profile.text.trim().isEmpty) return;
        setState(() => _savedProfile = _profile.text.trim());
      }, icon: const Icon(Icons.add_link_rounded), label: const Text('ثبت پیج')),
      if (_savedProfile != null) Card(child: ListTile(
        leading: const Icon(Icons.account_circle_rounded),
        title: Text(_savedProfile!, textDirection: TextDirection.ltr),
        trailing: IconButton(icon: const Icon(Icons.open_in_new), onPressed: () => _open(_savedProfile!)),
      )),
      const Divider(height: 30),
      Card(child: ListTile(
        leading: const Icon(Icons.send_rounded),
        title: const Text('کانال رسمی در پیام‌رسان بله'),
        subtitle: const Text('https://ble.ir/drmoosavi11', textDirection: TextDirection.ltr),
        trailing: const Icon(Icons.open_in_new),
        onTap: () => _open('https://ble.ir/drmoosavi11'),
      )),
      const SizedBox(height: 14),
      const Text(
        'محدودیت دسترسی: دریافت خودکار استوری پیج‌های دیگر از API رسمی عمومی اینستاگرام پشتیبانی نمی‌شود. این نسخه پیج را ذخیره و در برنامه اصلی باز می‌کند؛ برای آرشیو خودکار استوری، اتصال مجاز صاحب حساب و سرویس رسمی/مجاز سمت‌سرور لازم است. محتوای بله نیز در این نسخه از طریق پیوند کانال باز می‌شود و ادعای استخراج خودکار عکس و ویدئو نداریم.',
        textAlign: TextAlign.justify,
        style: TextStyle(color: Colors.grey, height: 1.8, fontSize: 12),
      ),
    ]),
  );
}
