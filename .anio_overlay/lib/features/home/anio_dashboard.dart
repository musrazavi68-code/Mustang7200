import 'package:flutter/material.dart';
import '../ai/ai_summary_page.dart';
import '../extra/extra_hub.dart';
import '../games/game_center_page.dart';
import '../news/article_page.dart';
import '../news/news_page.dart';
import '../news/news_service.dart';

const _anioNavy = Color(0xFF091329);
const _anioBlue = Color(0xFF1AB8EB);

class AnioDashboardPage extends StatelessWidget {
  const AnioDashboardPage({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_anioNavy, Color(0xFF142B48)],
            ),
          ),
          child: SafeArea(
            child: ListenableBuilder(
              listenable: newsService,
              builder: (context, _) => LayoutBuilder(
                builder: (context, bounds) {
                  final wide = bounds.maxWidth >= 650;
                  final articles = newsService.sorted(newsService.articles).take(8).toList();
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(wide ? 28 : 16, 16, wide ? 28 : 16, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 980),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.bubble_chart_rounded, color: _anioBlue, size: 30),
                                const SizedBox(width: 8),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('ANIO', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 2)),
                                    Text('ALL NEWS IN ONE', style: TextStyle(color: Color(0xFF8EA8C7), fontSize: 8, letterSpacing: 2)),
                                  ],
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'جست‌وجوی خبر',
                                  onPressed: () => _open(context, const NewsPage()),
                                  icon: const Icon(Icons.search_rounded, color: Colors.white),
                                ),
                                IconButton(
                                  tooltip: 'امکانات',
                                  onPressed: () => _open(context, const ExtraHubPage()),
                                  icon: const Icon(Icons.widgets_rounded, color: Colors.white),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            _mediaPanel(context),
                            const SizedBox(height: 16),
                            _assistantPanel(context),
                            const SizedBox(height: 16),
                            _weatherPanel(context),
                            const SizedBox(height: 20),
                            _sectionHeader('داغ‌ترین خبرها', 'مشاهده همه', () => _open(context, const NewsPage())),
                            const SizedBox(height: 10),
                            if (articles.isEmpty)
                              _emptyNews(context)
                            else
                              SizedBox(
                                height: wide ? 235 : 205,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: articles.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                                  itemBuilder: (context, index) => _articleCard(context, articles[index], wide),
                                ),
                              ),
                            const SizedBox(height: 20),
                            _dailyCard(),
                            const SizedBox(height: 18),
                            _sectionHeader('دسترسی سریع', 'همه امکانات', () => _open(context, const ExtraHubPage())),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _quickAction(context, Icons.newspaper_rounded, 'اخبار', () => _open(context, const NewsPage())),
                                _quickAction(context, Icons.summarize_rounded, 'خلاصه هوشمند', () => _open(context, const AiSummaryPage())),
                                _quickAction(context, Icons.sports_esports_rounded, 'بازی‌ها', () => _open(context, const GameCenterPage())),
                                _quickAction(context, Icons.cloud_rounded, 'آب‌وهوا', () => _open(context, const WeatherPage())),
                                _quickAction(context, Icons.palette_rounded, 'فرهنگ و هنر', () => _open(context, const PortalPage(kind: 'art'))),
                                _quickAction(context, Icons.work_rounded, 'استخدام', () => _open(context, const PortalPage(kind: 'jobs'))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

  Widget _mediaPanel(BuildContext context) => Container(
        height: 154,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF173866), Color(0xFF0D3D70), Color(0xFF26315D)],
          ),
          border: Border.all(color: const Color(0xFF2E78B2)),
          boxShadow: const [BoxShadow(color: Color(0x3327B9F2), blurRadius: 22, offset: Offset(0, 8))],
        ),
        child: Stack(
          children: [
            const Positioned(right: 0, top: 0, child: Icon(Icons.auto_awesome, color: Color(0x66FFFFFF), size: 28)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ویدئوها و اتفاقات برتر امروز', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                const Spacer(),
                const Text('منتخب خبرها، فناوری و سرگرمی', style: TextStyle(color: Color(0xFFB8D5F0), fontSize: 11)),
                const Spacer(),
                Align(
                  alignment: Alignment.center,
                  child: FilledButton.icon(
                    onPressed: () => _open(context, const PortalPage(kind: 'video')),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('پخش و کشف ویدئوها'),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFABD9F2), foregroundColor: _anioNavy),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _assistantPanel(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF102A49),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF3D78B0)),
        ),
        child: Column(
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome, color: Color(0xFFFFD479), size: 18),
                SizedBox(width: 8),
                Text('دستیار هوشمند ANIO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                Spacer(),
                Text('همراه تو', style: TextStyle(color: Color(0xFF78E6BC), fontSize: 11)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: 86,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFBFE0F5),
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [BoxShadow(color: Color(0x3327B9F2), blurRadius: 20)],
              ),
              child: const Icon(Icons.smart_toy_rounded, size: 54, color: Color(0xFF12304D)),
            ),
            const SizedBox(height: 10),
            const Text('چطور می‌تونم کمکت کنم؟', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 5),
            const Text('خبرها را خلاصه کنم، موضوعی را پیدا کنم یا با هم سرگرم شویم.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFA6BFDB), fontSize: 12, height: 1.6)),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(onPressed: () => _open(context, const NewsPage()), icon: const Icon(Icons.newspaper_rounded), label: const Text('اخبار')),
                FilledButton.tonalIcon(onPressed: () => _open(context, const AiSummaryPage()), icon: const Icon(Icons.summarize_rounded), label: const Text('خلاصه روز')),
                FilledButton.tonalIcon(onPressed: () => _open(context, const GameCenterPage()), icon: const Icon(Icons.sports_esports_rounded), label: const Text('سرگرمی')),
              ],
            ),
          ],
        ),
      );

  Widget _weatherPanel(BuildContext context) => InkWell(
        onTap: () => _open(context, const WeatherPage()),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF17385B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF3D78B0)),
          ),
          child: const Row(
            children: [
              Icon(Icons.cloud_queue_rounded, color: Color(0xFFABD9F2), size: 38),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('آب‌وهوا و پیش‌بینی هفتگی', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text('انتخاب شهر، پیش‌بینی ساعتی و هفتگی', style: TextStyle(color: Color(0xFFA6BFDB), fontSize: 11)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: Colors.white70),
            ],
          ),
        ),
      );

  Widget _sectionHeader(String title, String action, VoidCallback onTap) => Row(
        children: [
          Container(width: 4, height: 20, decoration: BoxDecoration(color: _anioBlue, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16))),
          TextButton(onPressed: onTap, child: Text(action, style: const TextStyle(color: Color(0xFF8DD5FF), fontSize: 11))),
        ],
      );

  Widget _articleCard(BuildContext context, dynamic article, bool wide) => InkWell(
        onTap: () => _open(context, ArticlePage(article)),
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: wide ? 260 : 235,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _articleImage(article),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xE8001020)]),
                  ),
                ),
                Positioned(top: 10, right: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xDD0D2944), borderRadius: BorderRadius.circular(12)), child: Text(article.category, style: const TextStyle(color: Color(0xFFBDE8FF), fontSize: 10, fontWeight: FontWeight.bold)))),
                Positioned(left: 12, right: 12, bottom: 12, child: Text(article.title, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, height: 1.4))),
              ],
            ),
          ),
        ),
      );

  Widget _articleImage(dynamic article) {
    final imageUrl = (article.image as String?)?.trim() ?? '';
    final articleUri = Uri.tryParse(article.link as String? ?? '');
    final host = articleUri != null && articleUri.hasAuthority ? articleUri.host : '';
    final favicon = host.isEmpty ? null : 'https://www.google.com/s2/favicons?domain=$host&sz=128';
    Widget fallback() => favicon == null
        ? _imageFallback()
        : Image.network(
            favicon,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _imageFallback(),
          );
    if (imageUrl.isEmpty) return fallback();
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback(),
    );
  }

  Widget _imageFallback() => Container(
        color: const Color(0xFF24415F),
        child: const Center(
          child: Icon(Icons.newspaper_rounded, size: 48, color: Color(0xFF8AB5D9)),
        ),
      );

  Widget _emptyNews(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFF17385B), borderRadius: BorderRadius.circular(18)),
        child: const Text('هنوز خبری دریافت نشده است. از بخش اخبار، منابع را به‌روزرسانی کن.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
      );

  Widget _dailyCard() => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: const Color(0xFFFFF4DF), borderRadius: BorderRadius.circular(23)),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Icon(Icons.wb_sunny_rounded, color: Color(0xFFCE8A26)), SizedBox(width: 8), Text('آیه امروز', style: TextStyle(color: Color(0xFF8B5B20), fontWeight: FontWeight.w900, fontSize: 12))]),
            SizedBox(height: 10),
            Text('فَإِنَّ مَعَ الْعُسْرِ يُسْرًا', textDirection: TextDirection.rtl, style: TextStyle(color: Color(0xFF4B351C), fontSize: 21, fontWeight: FontWeight.w900, height: 1.6)),
            SizedBox(height: 4),
            Text('پس بی‌تردید با دشواری، آسانی است. (سوره شرح، آیه ۶)', style: TextStyle(color: Color(0xFF765A38), fontSize: 12, height: 1.6)),
            Divider(color: Color(0xFFE8D5B5), height: 24),
            Text('حکمت روز', style: TextStyle(color: Color(0xFF8B5B20), fontWeight: FontWeight.w900, fontSize: 12)),
            SizedBox(height: 6),
            Text('ارزش هر انسان به اندازه چیزی است که آن را نیکو انجام می‌دهد.', style: TextStyle(color: Color(0xFF4B351C), fontSize: 13, fontWeight: FontWeight.w700, height: 1.7)),
            Text('برداشتی کوتاه از حکمت‌های نهج‌البلاغه', style: TextStyle(color: Color(0xFF987B57), fontSize: 10)),
          ],
        ),
      );

  Widget _quickAction(BuildContext context, IconData icon, String label, VoidCallback onTap) => SizedBox(
        width: 145,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(label, style: const TextStyle(fontSize: 11)),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF3D78B0)), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13)),
        ),
      );
}
