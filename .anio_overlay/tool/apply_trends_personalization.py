#!/usr/bin/env python3
from pathlib import Path
root = Path(__file__).resolve().parents[1]
lib = root / "lib"
service = lib / "features/news/news_service.dart"
dashboard = lib / "features/home/anio_dashboard.dart"
util = lib / "core/util.dart"

# Better Persian-readable extraction from RSS HTML.
u = util.read_text()
if "package:html/parser.dart" not in u:
    u = "import 'package:html/parser.dart' as html_parser;\n" + u
start = u.index("String stripHtml(String s) {")
end = u.index("\nfinal _months", start)
u = u[:start] + r"""String stripHtml(String s) {
  try {
    final fragment = html_parser.parseFragment(s);
    for (final node in fragment.querySelectorAll('script,style,noscript,svg,iframe')) {
      node.remove();
    }
    final out = StringBuffer();
    for (final node in fragment.nodes) {
      if (node is html_parser.Element &&
          ['p','div','br','li','h1','h2','h3','article','section'].contains(node.localName)) {
        out.write('\n');
      }
      out.write(node.text);
    }
    return out.toString()
        .replaceAll('\u00a0', ' ')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r' *\n *'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  } catch (_) {
    return s.replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<br\s*/?>|</p>|</div>|</li>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<').replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"').replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
""" + u[end:]
util.write_text(u)

s = service.read_text()
if "package:html/parser.dart" not in s:
    s = s.replace("import 'package:xml/xml.dart';", "import 'package:xml/xml.dart';\nimport 'package:html/parser.dart' as html_parser;", 1)
s = s.replace(
"  int get last24 => articles.where((a) => DateTime.now().difference(a.published).inHours < 24).length;",
"""  int get last24 => articles.where((a) {
    final age = DateTime.now().difference(a.published);
    return !age.isNegative && age.inHours < 24;
  }).length;

  // Editorial trend score: recency and media availability, never fabricated view counts.
  List<Article> get trending => List<Article>.of(articles)..sort((a, b) {
    int score(Article x) {
      final age = DateTime.now().difference(x.published).inHours.clamp(0, 168);
      final freshness = 168 - age;
      final image = (x.image?.isNotEmpty ?? false) ? 22 : 0;
      final video = RegExp(r'<(video|iframe)|youtube|aparat|\\.mp4', caseSensitive: false).hasMatch(x.content) ? 18 : 0;
      return freshness + image + video;
    }
    return score(b).compareTo(score(a));
  });""", 1)
s = s.replace(
"""    final m = RegExp(r\\'''<img[^>]+src=["']([^"']+)["']\\''', caseSensitive: false).firstMatch(content);
    return m?.group(1);""",
"""    try {
      final fragment = html_parser.parseFragment(content);
      for (final img in fragment.querySelectorAll('img')) {
        final raw = img.attributes['src'] ?? img.attributes['data-src'] ??
            img.attributes['data-original'] ?? img.attributes['data-lazy-src'];
        if (raw != null && raw.startsWith('http')) return raw;
      }
    } catch (_) {}
    final m = RegExp(r\\'''<img[^>]+(?:src|data-src|data-original|data-lazy-src)=["']([^"']+)["']\\''', caseSensitive: false).firstMatch(content);
    return m?.group(1);""", 1)
service.write_text(s)

# Personalize the first carousel after repeat visits using explicit article opens.
d = dashboard.read_text()
if "package:shared_preferences/shared_preferences.dart" not in d:
    d = d.replace("import 'package:flutter/material.dart';",
        "import 'package:flutter/material.dart';\nimport 'package:shared_preferences/shared_preferences.dart';\nimport 'package:url_launcher/url_launcher.dart';", 1)
d = d.replace("class AnioDashboardPage extends StatelessWidget {\n  const AnioDashboardPage({super.key});",
"""class AnioDashboardPage extends StatefulWidget {
  const AnioDashboardPage({super.key});
  @override
  State<AnioDashboardPage> createState() => _AnioDashboardPageState();
}

class _AnioDashboardPageState extends State<AnioDashboardPage> {
  int _visits = 0;
  String? _favoriteCategory;
  final Map<String, int> _categoryTaps = {};

  @override
  void initState() {
    super.initState();
    _loadInterest();
  }

  Future<void> _loadInterest() async {
    final prefs = await SharedPreferences.getInstance();
    _visits = (prefs.getInt('anio_home_visits') ?? 0) + 1;
    _favoriteCategory = prefs.getString('anio_favorite_category');
    for (final key in prefs.getKeys().where((k) => k.startsWith('anio_interest_'))) {
      _categoryTaps[key.substring('anio_interest_'.length)] = prefs.getInt(key) ?? 0;
    }
    if (_categoryTaps.isNotEmpty) {
      _favoriteCategory = _categoryTaps.entries.reduce((a,b) => a.value >= b.value ? a : b).key;
    }
    await prefs.setInt('anio_home_visits', _visits);
    if (mounted) setState(() {});
  }

  Future<void> _recordInterest(String category) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'anio_interest_' + category;
    final next = (prefs.getInt(key) ?? 0) + 1;
    await prefs.setInt(key, next);
    await prefs.setString('anio_favorite_category', category);
    if (mounted) setState(() {
      _categoryTaps[category] = next;
      _favoriteCategory = category;
    });
  }

  void _openArticle(BuildContext context, dynamic article) {
    _recordInterest(article.category as String);
    _open(context, ArticlePage(article));
  }""", 1)
d = d.replace("final articles = newsService.sorted(newsService.articles).take(8).toList();",
"""final allTrending = newsService.trending;
                  final personalized = _visits >= 2 && _favoriteCategory != null;
                  final articles = (personalized
                      ? [...allTrending.where((a) => a.category == _favoriteCategory), ...allTrending.where((a) => a.category != _favoriteCategory)]
                      : allTrending).take(10).toList();""", 1)
d = d.replace("_mediaPanel(context),", "_mediaPanel(context, articles),", 1)
d = d.replace("Widget _mediaPanel(BuildContext context) => Container(",
"""Widget _mediaPanel(BuildContext context, List<dynamic> articles) {
    final featured = articles.where((a) => a.image != null && a.image.toString().isNotEmpty).firstOrNull;
    final isVideo = featured != null && RegExp(r'<(video|iframe)|youtube|aparat|\\.mp4', caseSensitive: false).hasMatch(featured.content);
    final title = _visits >= 2 && _favoriteCategory != null
        ? 'منتخب‌های داغ ' + _favoriteCategory!
        : 'تصاویر و ویدئوهای داغ امروز';
    return InkWell(
      onTap: featured == null ? () => _open(context, const NewsPage()) : () => _openArticle(context, featured),
      borderRadius: BorderRadius.circular(26),
      child: Container(""", 1)
d = d.replace("""        child: Stack(
          children: [
            const Positioned(right: 0, top: 0, child: Icon(Icons.auto_awesome, color: Color(0x66FFFFFF), size: 28)),""",
"""        child: Stack(
          fit: StackFit.expand,
          children: [
            if (featured != null) ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: ArticleImage(imageUrl: featured.image as String?, articleUrl: featured.link as String),
            ),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x22000000), Color(0xEE07152B)]))),
            if (isVideo) const Center(child: Icon(Icons.play_circle_fill_rounded, size: 62, color: Colors.white)),
            const Positioned(right: 0, top: 0, child: Icon(Icons.auto_awesome, color: Color(0xAAFFFFFF), size: 28)),""", 1)
d = d.replace("Text('ویدئوها و اتفاقات برتر امروز',", "Text(title,", 1)
d = d.replace("""onPressed: () => _open(context, const PortalPage(kind: 'video')),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('پخش و کشف ویدئوها'),""",
"""onPressed: featured == null
                        ? () => _open(context, const NewsPage())
                        : () => launchUrl(Uri.parse(featured.link), mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(isVideo ? 'تماشای ویدئو در سایت مرجع' : 'مشاهده خبر در سایت مرجع'),""", 1)
d = d.replace("""      ),
    );

  Widget _assistantPanel""", """      ),
    ),
    );
  }

  Widget _assistantPanel""", 1)
d = d.replace("onTap: () => _open(context, ArticlePage(article)),", "onTap: () => _openArticle(context, article),", 1)
dashboard.write_text(d)
print("ANIO trend personalization and Persian RSS extraction applied")
