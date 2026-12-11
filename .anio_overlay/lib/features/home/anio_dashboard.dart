import 'package:flutter/material.dart';

import '../ai/ai_summary_page.dart';
import '../assistant/news_assistant_panel.dart';
import '../extra/extra_hub.dart';
import '../games/game_center_page.dart';
import '../news/article_image.dart';
import '../news/article_page.dart';
import '../news/news_page.dart';
import '../news/news_service.dart';
import '../sports/sports_hub_page.dart';
import '../sports/trending_media_panel.dart';

const _ink = Color(0xFF07111F);
const _surface = Color(0xFF101F32);
const _surfaceRaised = Color(0xFF172B43);
const _line = Color(0xFF29435F);
const _cyan = Color(0xFF42D8F5);
const _muted = Color(0xFF9BB0C8);

/// ANIO editorial dashboard: a more magazine-like alternative to the
/// original tile dashboard. It continues to use the existing Article model
/// and newsService; no parallel news store is introduced.
class AnioDashboardPage extends StatefulWidget {
  const AnioDashboardPage({super.key});

  @override
  State<AnioDashboardPage> createState() => _AnioDashboardPageState();
}

class _AnioDashboardPageState extends State<AnioDashboardPage> {
  final _search = TextEditingController();
  String _query = '';
  String? _category;
  int _take = 12;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  String _clean(String value) => value
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('\u200c', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  List<dynamic> _filtered(List<dynamic> source) {
    final q = _clean(_query);
    return source.where((article) {
      if (_category != null && article.category != _category) return false;
      if (q.isEmpty) return true;
      return _clean('${article.title} ${article.content} ${article.category} ${article.feedTitle}')
          .contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _ink,
          body: SafeArea(
            child: ListenableBuilder(
              listenable: newsService,
              builder: (context, _) {
                final all = newsService.personalizedTrending.toList();
                final filtered = _filtered(all);
                final categories = all
                    .map((a) => a.category as String)
                    .where((c) => c.trim().isNotEmpty)
                    .toSet()
                    .toList()
                  ..sort();

                return RefreshIndicator(
                  color: _cyan,
                  backgroundColor: _surfaceRaised,
                  onRefresh: () async {
                    if (!newsService.refreshing) await newsService.refresh();
                  },
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 26),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _header(all.length),
                            const SizedBox(height: 18),
                            _leadPanel(all),
                            const SizedBox(height: 18),
                            const NewsAssistantPanel(),
                            const SizedBox(height: 18),
                            _sectionTitle('نبض خبرها', 'رسانه‌های پربازدید'),
                            const SizedBox(height: 10),
                            if (all.isNotEmpty)
                              SizedBox(
                                height: 190,
                                child: TrendingMediaPanel(
                                  articles: all.take(8).toList(),
                                  onArticleTap: (a) => _open(ArticlePage(a)),
                                ),
                              )
                            else
                              _empty('هنوز خبری دریافت نشده است. صفحه را پایین بکشید تا منابع تازه‌سازی شوند.'),
                            const SizedBox(height: 22),
                            _sectionTitle('جریان خبر', '${filtered.length} خبر'),
                            const SizedBox(height: 10),
                            _searchBox(),
                            const SizedBox(height: 10),
                            if (categories.isNotEmpty)
                              SizedBox(
                                height: 42,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    _categoryChip('همه', _category == null,
                                        () => setState(() { _category = null; _take = 12; })),
                                    for (final c in categories)
                                      _categoryChip(c, _category == c,
                                          () => setState(() { _category = c; _take = 12; })),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 12),
                            if (filtered.isEmpty)
                              _empty('موردی با این جست‌وجو یا دسته‌بندی پیدا نشد.')
                            else
                              _editorialList(filtered.take(_take).toList()),
                            if (filtered.length > _take)
                              Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: OutlinedButton(
                                  onPressed: () => setState(() => _take += 12),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _cyan,
                                    side: const BorderSide(color: _line),
                                  ),
                                  child: const Text('نمایش خبرهای بیشتر'),
                                ),
                              ),
                            const SizedBox(height: 22),
                            _quickLinks(),
                            const SizedBox(height: 18),
                            _dailyNote(),
                          ]),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

  Widget _header(int count) => Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _cyan.withValues(alpha: .35)),
            ),
            child: const Icon(Icons.bolt_rounded, color: _cyan, size: 27),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ANIO', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: 2)),
                Text('خبرها، یک‌جا؛ روشن و هوشمند', style: TextStyle(color: _muted, fontSize: 10)),
              ],
            ),
          ),
          _headerButton(Icons.auto_awesome_rounded, 'خلاصه هوشمند',
              () => _open(const AiSummaryPage())),
          const SizedBox(width: 5),
          _headerButton(Icons.widgets_rounded, 'امکانات',
              () => _open(const ExtraHubPage())),
        ],
      );

  Widget _headerButton(IconData icon, String label, VoidCallback onTap) =>
      IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white70),
      );

  Widget _leadPanel(List<dynamic> articles) {
    final lead = articles.isEmpty ? null : articles.first;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF173B59), Color(0xFF102236), Color(0xFF0D1929)],
        ),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: _cyan, borderRadius: BorderRadius.circular(20)),
                child: const Text('نمای اول', style: TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 10)),
              ),
              const Spacer(),
              Text('${articles.length} خبر آماده', style: const TextStyle(color: _muted, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 13),
          if (lead == null)
            const Text('به ANIO خوش آمدید', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900))
          else
            InkWell(
              onTap: () => _open(ArticlePage(lead)),
              borderRadius: BorderRadius.circular(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: SizedBox(
                      height: 174,
                      width: double.infinity,
                      child: ArticleImage(imageUrl: lead.image as String?, articleUrl: lead.link as String),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(lead.category, style: const TextStyle(color: _cyan, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Text(lead.title, maxLines: 3, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.5, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(Icons.bubble_chart_rounded, color: _cyan, size: 17),
              const SizedBox(width: 6),
              const Expanded(child: Text('دستیار خبری آماده پاسخ‌گویی است', style: TextStyle(color: _muted, fontSize: 10))),
              TextButton(onPressed: () => _open(const NewsPage()),
                  child: const Text('همه خبرها', style: TextStyle(color: _cyan))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String trailing) => Row(
        children: [
          Container(width: 4, height: 19, decoration: BoxDecoration(color: _cyan, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
          const Spacer(),
          Text(trailing, style: const TextStyle(color: _muted, fontSize: 10)),
        ],
      );

  Widget _searchBox() => TextField(
        controller: _search,
        onChanged: (value) => setState(() { _query = value; _take = 12; }),
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'جست‌وجو در عنوان، متن و دسته خبر...',
          hintStyle: const TextStyle(color: _muted, fontSize: 11),
          prefixIcon: const Icon(Icons.search_rounded, color: _cyan),
          filled: true,
          fillColor: _surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _line)),
        ),
      );

  Widget _categoryChip(String label, bool selected, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 7),
        child: ChoiceChip(
          label: Text(label, style: TextStyle(color: selected ? _ink : Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          selected: selected,
          showCheckmark: false,
          selectedColor: _cyan,
          backgroundColor: _surfaceRaised,
          side: const BorderSide(color: _line),
          onSelected: (_) => onTap(),
        ),
      );

  Widget _editorialList(List<dynamic> articles) => Column(
        children: [
          for (var i = 0; i < articles.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _newsRow(articles[i], i),
            ),
        ],
      );

  Widget _newsRow(dynamic article, int index) => Material(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: () => _open(ArticlePage(article)),
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: _line.withValues(alpha: .75))),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: index % 4 == 0 ? 112 : 88, height: 86,
                      child: ArticleImage(imageUrl: article.image as String?, articleUrl: article.link as String)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(article.category, style: const TextStyle(color: _cyan, fontSize: 9, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      Text(article.title, maxLines: 3, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(article.feedTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 9)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left_rounded, color: _muted),
              ],
            ),
          ),
        ),
      );

  Widget _empty(String message) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: _line)),
        child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted, height: 1.6, fontSize: 12)),
      );

  Widget _quickLinks() => Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          _quick(Icons.emoji_events_rounded, 'ورزش', () => _open(const SportsHubPage())),
          _quick(Icons.sports_esports_rounded, 'بازی‌ها', () => _open(const GameCenterPage())),
          _quick(Icons.auto_awesome_rounded, 'خلاصه AI', () => _open(const AiSummaryPage())),
          _quick(Icons.widgets_rounded, 'همه امکانات', () => _open(const ExtraHubPage())),
          _quick(Icons.newspaper_rounded, 'فهرست خبرها', () => _open(const NewsPage())),
        ],
      );

  Widget _quick(IconData icon, String label, VoidCallback onTap) => ActionChip(
        avatar: Icon(icon, color: _cyan, size: 17),
        label: Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
        backgroundColor: _surfaceRaised,
        side: const BorderSide(color: _line),
        onPressed: onTap,
      );

  Widget _dailyNote() => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: const Color(0xFF172B36), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF426A68))),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Icon(Icons.wb_sunny_rounded, color: Color(0xFFFFC56B), size: 18), SizedBox(width: 7), Text('مکث روزانه', style: TextStyle(color: Color(0xFFFFD18B), fontWeight: FontWeight.w900, fontSize: 12))]),
            SizedBox(height: 9),
            Text('فَإِنَّ مَعَ الْعُسْرِ يُسْرًا', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, height: 1.7)),
            Text('پس بی‌تردید با دشواری، آسانی است. (سوره شرح، آیه ۶)', style: TextStyle(color: Color(0xFFB8C9C8), fontSize: 11, height: 1.7)),
          ],
        ),
      );
}
