#!/usr/bin/env python3
from pathlib import Path

root = Path(__file__).resolve().parents[1]
lib = root / "lib" / "features" / "news"
models = lib / "news_models.dart"
service = lib / "news_service.dart"
news_page = lib / "news_page.dart"
article_page = lib / "article_page.dart"

def replace_once(path, old, new, label):
    data = path.read_text()
    if new in data:
        return
    if old not in data:
        raise SystemExit(f"ANIO repair: expected source pattern missing: {label}")
    path.write_text(data.replace(old, new, 1))

# Persist optional direct media URLs without breaking existing saved article records.
replace_once(models,
    "  final String? image;\n  final DateTime published;",
    "  final String? image;\n  final String? mediaUrl;\n  final DateTime published;",
    "article media model")
replace_once(models,
    "    this.image,\n    this.read = false,",
    "    this.image,\n    this.mediaUrl,\n    this.read = false,",
    "article media constructor")
replace_once(models,
    "        'i': image,\n        'p':",
    "        'i': image,\n        'm': mediaUrl,\n        'p':",
    "article media serialization")
replace_once(models,
    "        image: j['i'],\n        published:",
    "        image: j['i'],\n        mediaUrl: j['m'],\n        published:",
    "article media deserialization")

# Track feed failures visibly; merge newly configured defaults into existing installs.
data = service.read_text()
if "package:html/parser.dart" not in data:
    data = data.replace("import 'package:xml/xml.dart';",
                        "import 'package:xml/xml.dart';\nimport 'package:html/parser.dart' as html_parser;", 1)
data = data.replace("  bool refreshing = false;\n  DateTime? lastUpdate;",
                    "  bool refreshing = false;\n  DateTime? lastUpdate;\n  final Map<String, String> feedErrors = {};\n  final Set<String> successfulFeeds = {};", 1)
data = data.replace(
    "      feeds = [for (final f in (d['feeds'] as List? ?? [])) Feed.fromJson(Map<String, dynamic>.from(f))];",
    "      final savedFeeds = [for (final f in (d['feeds'] as List? ?? [])) Feed.fromJson(Map<String, dynamic>.from(f))];\n      final savedIds = savedFeeds.map((f) => f.id).toSet();\n      feeds = [...savedFeeds, ...kDefaultFeeds.where((f) => !savedIds.contains(f.id))];",
    1)
data = data.replace(
    "  int get last24 => articles.where((a) => DateTime.now().difference(a.published).inHours < 24).length;",
    "  int get last24 => articles.where((a) { final age = DateTime.now().difference(a.published); return !age.isNegative && age.inHours < 24; }).length;",
    1)
data = data.replace(
    "    feeds.removeWhere((e) => e.id == f.id);\n    articles.removeWhere",
    "    feeds.removeWhere((e) => e.id == f.id);\n    feedErrors.remove(f.id);\n    successfulFeeds.remove(f.id);\n    articles.removeWhere",
    1)

if "String? _image(XmlElement item, String content, String base)" not in data:
    start = data.index("  String? _image(XmlElement item, String content) {")
    end = data.index("\n  Future<List<Article>> _fetchFeed(Feed f) async {", start)
    helpers = r"""
      String? _resolveUrl(String? raw, String base) {
        if (raw == null) return null;
        final value = raw.trim().replaceAll('&amp;', '&');
        if (value.isEmpty || value.startsWith('data:')) return null;
        final parsed = Uri.tryParse(value);
        if (parsed == null) return null;
        final resolved = parsed.hasScheme ? parsed : Uri.tryParse(base)?.resolveUri(parsed);
        if (resolved == null || !{'http', 'https'}.contains(resolved.scheme)) return null;
        return resolved.toString();
      }
    
      String? _image(XmlElement item, String content, String base) {
        for (final node in item.descendants.whereType<XmlElement>()) {
          final local = node.name.local.toLowerCase();
          final type = (node.getAttribute('type') ?? '').toLowerCase();
          final medium = (node.getAttribute('medium') ?? '').toLowerCase();
          final raw = node.getAttribute('url') ?? node.getAttribute('href');
          if (raw != null && !type.startsWith('video/') && medium != 'video' && (local == 'thumbnail' || local == 'content' ||
              (local == 'enclosure' && (type.startsWith('image/') || type.isEmpty)))) {
            final resolved = _resolveUrl(raw, base);
            if (resolved != null) return resolved;
          }
          final parent = node.parent;
          if (local == 'url' && parent is XmlElement && parent.name.local == 'image') {
            final resolved = _resolveUrl(node.innerText, base);
            if (resolved != null) return resolved;
          }
        }
        try {
          final fragment = html_parser.parseFragment(content);
          for (final img in fragment.querySelectorAll('img')) {
            final raw = img.attributes['src'] ??
                img.attributes['data-src'] ??
                img.attributes['data-original'] ??
                img.attributes['data-lazy-src'] ??
                img.attributes['srcset']?.split(',').first.trim().split(RegExp(r'\s+')).first;
            final resolved = _resolveUrl(raw, base);
            if (resolved != null) return resolved;
          }
        } catch (_) {}
        return null;
      }
    
      String? _mediaUrl(XmlElement item, String content, String base) {
        for (final node in item.descendants.whereType<XmlElement>()) {
          final type = (node.getAttribute('type') ?? '').toLowerCase();
          final medium = (node.getAttribute('medium') ?? '').toLowerCase();
          final raw = node.getAttribute('url') ?? node.getAttribute('href');
          if (raw != null && (type.startsWith('video/') || medium == 'video')) {
            return _resolveUrl(raw, base);
          }
        }
        try {
          final fragment = html_parser.parseFragment(content);
          for (final node in fragment.querySelectorAll('iframe, video, source')) {
            final raw = node.attributes['src'] ?? node.attributes['data-src'];
            final resolved = _resolveUrl(raw, base);
            if (resolved != null) return resolved;
          }
        } catch (_) {}
        return null;
      }
    """
    data = data[:start] + helpers + data[end:]
data = data.replace("      if (r.statusCode != 200) return [];",
                    "      if (r.statusCode != 200) { feedErrors[f.id] = 'HTTP ${r.statusCode}'; successfulFeeds.remove(f.id); return []; }", 1)
data = data.replace("          image: _image(it, content),\n          published:",
                    "          image: _image(it, content, link),\n          mediaUrl: _mediaUrl(it, content, link),\n          published:")
data = data.replace("      return out;\n    } catch (_) {\n      return [];",
                    "      if (out.isEmpty) { feedErrors[f.id] = 'فید پاسخ داد اما مطلب قابل‌خواندن نداشت'; successfulFeeds.remove(f.id); }\n      else { feedErrors.remove(f.id); successfulFeeds.add(f.id); }\n      return out;\n    } catch (e) {\n      feedErrors[f.id] = e.toString().replaceFirst('Exception: ', '');\n      successfulFeeds.remove(f.id);\n      return [];",
                    1)
service.write_text(data)

# Shared image component: original image -> publisher favicon -> local placeholder.
image_widget = r"""import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class ArticleImage extends StatelessWidget {
  final String? imageUrl;
  final String articleUrl;
  final BoxFit fit;
  const ArticleImage({super.key, required this.imageUrl, required this.articleUrl, this.fit = BoxFit.cover});

  String? get _favicon {
    final uri = Uri.tryParse(articleUrl);
    if (uri == null || !uri.hasAuthority) return null;
    return 'https://www.google.com/s2/favicons?domain=${uri.host}&sz=128';
  }

  Widget _fallback(BuildContext context) => Container(
    color: const Color(0xFF24415F),
    alignment: Alignment.center,
    child: const Icon(Icons.article_rounded, size: 38, color: Color(0xFF8AB5D9)),
  );

  @override
  Widget build(BuildContext context) {
    Widget fallback() {
      final icon = _favicon;
      if (icon == null) return _fallback(context);
      return CachedNetworkImage(
        imageUrl: icon, fit: BoxFit.contain,
        placeholder: (_, __) => _fallback(context),
        errorWidget: (_, __, ___) => _fallback(context),
      );
    }
    final url = imageUrl?.trim() ?? '';
    if (url.isEmpty) return fallback();
    return CachedNetworkImage(
      imageUrl: url, fit: fit,
      placeholder: (_, __) => _fallback(context),
      errorWidget: (_, __, ___) => fallback(),
    );
  }
}
"""
(lib / "article_image.dart").write_text(image_widget)

# Replace image rendering in news cards and article view.
news = news_page.read_text()
if "import 'article_image.dart';" not in news:
    news = news.replace("import 'article_page.dart';", "import 'article_page.dart';\nimport 'article_image.dart';", 1)
news = news.replace("import 'package:cached_network_image/cached_network_image.dart';\n", "", 1)
old = """            a.image != null
                ? CachedNetworkImage(imageUrl: a.image!, fit: BoxFit.cover, placeholder: (c, u) => _placeholder(), errorWidget: (c, u, e) => _placeholder())
                : _placeholder(),"""
new = "            ArticleImage(imageUrl: a.image, articleUrl: a.link),"
if old in news: news = news.replace(old, new, 1)
old = """          child: a.image != null
              ? CachedNetworkImage(imageUrl: a.image!, fit: BoxFit.cover, errorWidget: (c, u, e) => _placeholder())
              : _placeholder(),"""
new = "          child: ArticleImage(imageUrl: a.image, articleUrl: a.link),"
if old in news: news = news.replace(old, new, 1)
start = news.find("  Widget _placeholder() => Container(")
if start >= 0:
    end = news.find("\n\n  Widget _tile", start)
    if end >= 0: news = news[:start] + news[end+2:]
news_page.write_text(news)

article = article_page.read_text()
if "import 'article_image.dart';" not in article:
    article = article.replace("import 'news_models.dart';", "import 'news_models.dart';\nimport 'article_image.dart';", 1)
article = article.replace("import 'package:cached_network_image/cached_network_image.dart';\n", "", 1)
article = article.replace(
    "RegExp(r'''<img[^>]+src=[\"']([^\"']+)[\"']''', caseSensitive: false)",
    "RegExp(r'''<img[^>]+(?:src|data-src|data-original|data-lazy-src)=[\"']([^\"']+)[\"']''', caseSensitive: false)")
article = article.replace(
    "        .map((m) => m.group(1)!)\n        .toSet()",
    "        .map((m) => m.group(1)!)\n        .map((raw) { final uri = Uri.tryParse(raw); return uri == null ? '' : (uri.hasScheme ? uri : Uri.parse(a.link).resolveUri(uri)).toString(); })\n        .where((url) => url.startsWith('http://') || url.startsWith('https://'))\n        .toSet()", 1)
article = article.replace(
    "child: CachedNetworkImage(imageUrl: u, errorWidget: (c, x, e) => const SizedBox()),",
    "child: ArticleImage(imageUrl: u, articleUrl: a.link, fit: BoxFit.contain),", 1)
needle = """          const SizedBox(height: 20),
          FilledButton.tonal(
            onPressed: () => launchUrl(Uri.parse(a.link), mode: LaunchMode.externalApplication),
            child: const Text('ورود به سایت'),
          ),"""
replacement = """          if (a.mediaUrl != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => launchUrl(Uri.parse(a.link), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: const Text('تماشای ویدئو در سایت مرجع'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.tonal(
            onPressed: () => launchUrl(Uri.parse(a.link), mode: LaunchMode.externalApplication),
            child: const Text('ورود به سایت ناشر'),
          ),"""
if needle in article: article = article.replace(needle, replacement, 1)
article_page.write_text(article)

print("ANIO image/news/media repairs applied")


# Persian HTML extraction and local interest ranking.
# These patches are idempotent and fail fast when the upstream source layout changes.
def patch_file(path, marker, old, new, label):
    data = path.read_text()
    if marker in data:
        return
    if old not in data:
        raise SystemExit(f"ANIO repair: expected source pattern missing: {label}")
    path.write_text(data.replace(old, new, 1))

util = root / "lib" / "core" / "util.dart"
u = util.read_text()
if "package:html/dom.dart" not in u:
    u = "import 'package:html/dom.dart' as dom;\nimport 'package:html/parser.dart' as html_parser;\n" + u
start = u.find("String stripHtml(String s) {")
end = u.find("\nfinal _months", start)
if start < 0 or end < 0:
    raise SystemExit("ANIO repair: stripHtml boundaries not found")
if "dom.Node node" not in u[start:end]:
    clean = r"""String stripHtml(String s) {
  final fragment = html_parser.parseFragment(s);
  String readNode(dom.Node node) {
    if (node is dom.Text) return node.text;
    if (node is dom.Element) {
      final tag = (node.localName ?? '').toLowerCase();
      if (const {'script', 'style', 'noscript', 'svg', 'iframe', 'template'}.contains(tag)) return '';
      if (tag == 'br' || tag == 'hr') return '\n';
      final inner = node.nodes.map(readNode).join();
      if (const {'p', 'div', 'li', 'h1', 'h2', 'h3', 'h4', 'article', 'section', 'blockquote'}.contains(tag)) {
        return '\n' + inner + '\n';
      }
      return inner;
    }
    return node.nodes.map(readNode).join();
  }
  final raw = fragment.nodes.map(readNode).join();
  return raw
      .replaceAll('\u00a0', ' ')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
"""
    u = u[:start] + clean + u[end:]
    util.write_text(u)

# Persist category interaction counts locally; personalization starts after three explicit opens.
data = service.read_text()
if "Map<String, int> categoryOpens" not in data:
    data = data.replace(
        "  bool hideRead = false;\n",
        "  bool hideRead = false;\n  Map<String, int> categoryOpens = {};\n  String? manualPreferredCategory;\n", 1)
if "manualPreferredCategory = d['preferredCategory']" not in data:
    data = data.replace(
        "      hideRead = d['hide'] ?? false;\n",
        "      hideRead = d['hide'] ?? false;\n      categoryOpens = Map<String, int>.from(d['categoryOpens'] as Map? ?? {});\n      manualPreferredCategory = d['preferredCategory'] as String?;\n", 1)
if "'categoryOpens': categoryOpens" not in data:
    data = data.replace(
        "        'hide': hideRead,\n",
        "        'hide': hideRead,\n        'categoryOpens': categoryOpens,\n        'preferredCategory': manualPreferredCategory,\n", 1)
if "List<Article> get personalizedTrending" not in data:
    anchor = "  List<String> get categories => feeds.map((f) => f.category).toSet().toList();\n"
    if anchor not in data:
        raise SystemExit("ANIO repair: news category getter not found")
    methods = r"""
  int get totalCategoryOpens => categoryOpens.values.fold(0, (sum, value) => sum + value);

  String? get preferredCategory {
    if (manualPreferredCategory != null) return manualPreferredCategory;
    if (totalCategoryOpens < 3 || categoryOpens.isEmpty) return null;
    return categoryOpens.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  List<Article> get personalizedTrending {
    final result = List<Article>.of(articles);
    final preferred = preferredCategory;
    result.sort((a, b) {
      if (preferred != null && a.category != b.category) {
        if (a.category == preferred) return -1;
        if (b.category == preferred) return 1;
      }
      return b.published.compareTo(a.published);
    });
    return result;
  }

  Future<void> recordInterest(Article article) async {
    article.read = true;
    await recordCategoryInterest(article.category);
  }

  Future<void> recordCategoryInterest(String value) async {
    final category = value.trim();
    if (category.isEmpty) return;
    categoryOpens[category] = (categoryOpens[category] ?? 0) + 1;
    notifyListeners();
    await save();
  }

  Future<void> setPreferredCategory(String category) async {
    manualPreferredCategory = category;
    notifyListeners();
    await save();
  }

  Future<void> clearInterests() async {
    categoryOpens.clear();
    manualPreferredCategory = null;
    notifyListeners();
    await save();
  }
"""
    data = data.replace(anchor, anchor + methods, 1)
    service.write_text(data)

article = article_page.read_text()
old_open = "    WidgetsBinding.instance.addPostFrameCallback((_) => newsService.markRead(widget.article));"
new_open = """    WidgetsBinding.instance.addPostFrameCallback((_) {
      newsService.recordInterest(widget.article);
    });"""
if old_open in article:
    article = article.replace(old_open, new_open, 1)
elif "newsService.recordInterest(widget.article)" not in article:
    raise SystemExit("ANIO repair: article open callback pattern not found")
article_page.write_text(article)

# Fetch the full Persian Varzesh3 story when its public article endpoint is available.
article = article_page.read_text()
if "import '../sports/sports_data_service.dart';" not in article:
    article = article.replace(
        "import 'news_service.dart';",
        "import 'news_service.dart';\nimport '../sports/sports_data_service.dart';",
        1,
    )
if "final SportsDataService _sports" not in article:
    article = article.replace(
        "class _ArticlePageState extends State<ArticlePage> {",
        """class _ArticlePageState extends State<ArticlePage> {
  final SportsDataService _sports = SportsDataService();
  String? _varzesh3Body;
  bool _loadingVarzesh3Body = false;
  String? _varzesh3Error;""",
        1,
    )
    if "_loadVarzesh3Body();" not in article:
        interest_idx = article.find("newsService.recordInterest(widget.article);")
        if interest_idx < 0:
            raise SystemExit("ANIO repair: article interest callback not found")
        callback_end = article.find("});", interest_idx)
        if callback_end < 0:
            raise SystemExit("ANIO repair: article interest callback end not found")
        article = article[:callback_end + 3] + "\n    _loadVarzesh3Body();" + article[callback_end + 3:]
    remote_method = r'''
  Future<void> _loadVarzesh3Body() async {
    final article = widget.article;
    if (article.feedId != 'varzesh3') return;
    final match = RegExp(r'/news/(\d+)').firstMatch(article.link);
    if (match == null) return;
    setState(() => _loadingVarzesh3Body = true);
    try {
      final body = await _sports.loadArticleText(int.parse(match.group(1)!));
      if (mounted && body != null && body.trim().isNotEmpty) {
        setState(() => _varzesh3Body = body);
      }
    } catch (error) {
      if (mounted) setState(() => _varzesh3Error = error.toString());
    } finally {
      if (mounted) setState(() => _loadingVarzesh3Body = false);
    }
  }

  @override
  void dispose() {
    _sports.dispose();
    super.dispose();
  }

'''
    build_idx = article.find("Widget build(BuildContext context)")
    if build_idx < 0:
        raise SystemExit("ANIO repair: article build method marker not found")
    override_idx = article.rfind("@override", 0, build_idx)
    if override_idx < 0:
        override_idx = build_idx
    article = article[:override_idx] + remote_method + article[override_idx:]
    article = article.replace(
        ".allMatches(a.content)",
        ".allMatches(_varzesh3Body ?? a.content)",
        1,
    )
    article = article.replace(
        "final body = stripHtml(a.content);",
        "final body = stripHtml(_varzesh3Body ?? a.content);",
        1,
    )
    article = article.replace(
        "          if (body.isNotEmpty) Text(body, style: const TextStyle(fontSize: 15, height: 1.9)),",
        "          if (_loadingVarzesh3Body) const LinearProgressIndicator(),\n          if (_varzesh3Error != null && _varzesh3Body == null) const Text('دریافت متن کامل از ورزش سه ممکن نشد؛ متن RSS نمایش داده می‌شود.', style: TextStyle(fontSize: 11, color: Colors.orangeAccent)),\n          if (body.isNotEmpty) Text(body, style: const TextStyle(fontSize: 15, height: 1.9)),",
        1,
    )
article_page.write_text(article)

# Enable deterministic Flutter unit tests on every build.
pubspec = root / "pubspec.yaml"
pubspec_text = pubspec.read_text()
if "flutter_test:" not in pubspec_text:
    if "dev_dependencies:" in pubspec_text:
        raise SystemExit("ANIO repair: dev_dependencies exists but flutter_test is missing; update it explicitly")
    pubspec.write_text(pubspec_text.rstrip() + "\n\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n")

# Fail the build if any expected repair was silently skipped.
checks = {
    "article media model": "mediaUrl" in models.read_text() and "'m': mediaUrl" in models.read_text(),
    "RSS media extraction": "_mediaUrl(XmlElement item, String content, String base)" in service.read_text() and "mediaUrl: _mediaUrl(it, content, link)" in service.read_text(),
    "feed diagnostics": "feedErrors" in service.read_text() and "successfulFeeds" in service.read_text(),
    "Persian DOM extraction": "dom.Node node" in util.read_text(),
    "shared article image": "ArticleImage(" in news_page.read_text() and "ArticleImage(" in article_page.read_text(),
    "source-site media action": "تماشای ویدئو در سایت مرجع" in article_page.read_text(),
    "full Varzesh3 article": "loadArticleText" in article_page.read_text() and "SportsDataService" in article_page.read_text(),
    "local personalization": "personalizedTrending" in service.read_text() and "recordCategoryInterest" in service.read_text(),
    "Flutter test dependency": "flutter_test:" in pubspec.read_text(),
    "news category taxonomy": "class NewsCategoryStyle" in (lib / "features" / "news" / "news_category_style.dart").read_text(),
}
missing = [name for name, passed in checks.items() if not passed]
if missing:
    raise SystemExit("ANIO repair verification failed: " + ", ".join(missing))

print("ANIO news, media, Persian extraction and personalization repairs verified")

# Category-aware one-pixel frames for the main news list.
category_import = "import 'news_category_style.dart';"
if category_import not in news:
    anchor = "import 'article_image.dart';"
    if anchor in news:
        news = news.replace(anchor, anchor + "\n" + category_import, 1)
    else:
        first_import = news.find("import ")
        if first_import < 0:
            raise SystemExit("ANIO repair: news page import section not found")
        line_end = news.find("\n", first_import)
        news = news[:line_end + 1] + category_import + "\n" + news[line_end + 1:]

def _statement_end(source, start):
    paren = bracket = brace = 0
    quote = None
    triple = False
    escaped = False
    i = start
    while i < len(source):
        ch = source[i]
        if quote is not None:
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif triple and source.startswith(quote * 3, i):
                quote = None
                triple = False
                i += 2
            elif not triple and ch == quote:
                quote = None
        else:
            if ch in ("'", '"'):
                quote = ch
                triple = source.startswith(ch * 3, i)
                if triple:
                    i += 2
            elif ch == '(':
                paren += 1
            elif ch == ')':
                paren -= 1
            elif ch == '[':
                bracket += 1
            elif ch == ']':
                bracket -= 1
            elif ch == '{':
                brace += 1
            elif ch == '}':
                brace -= 1
            elif ch == ';' and paren == 0 and bracket == 0 and brace == 0:
                return i
        i += 1
    return -1

def _wrap_news_tile(source):
    if "NewsCategoryFrame(" in source:
        return source
    import re
    match = re.search(r"Widget\s+_tile\s*\(([^)]*)\)\s*(=>|\{)", source)
    if not match:
        raise SystemExit("ANIO repair: expected news card builder Widget _tile(...) not found")
    signature = match.group(1)
    parameter = re.search(r"(?:required\s+)?(?:[A-Za-z_]\w*(?:<[^>]+>)?\??)\s+([A-Za-z_]\w*)", signature)
    if not parameter:
        raise SystemExit("ANIO repair: could not identify article parameter in _tile")
    article_var = parameter.group(1)
    if match.group(2) == "=>":
        expression_start = match.end()
        while expression_start < len(source) and source[expression_start].isspace():
            expression_start += 1
        expression_end = _statement_end(source, expression_start)
        if expression_end < 0:
            raise SystemExit("ANIO repair: could not locate end of _tile expression")
        expression = source[expression_start:expression_end].strip()
        wrapped = (
            "NewsCategoryFrame(category: " + article_var + ".category.toString(), "
            "title: " + article_var + ".title.toString(), "
            "content: " + article_var + ".content.toString(), "
            "feedId: " + article_var + ".feedId.toString(), "
            "child: (" + expression + "))"
        )
        return source[:expression_start] + wrapped + source[expression_end:]
    body_start = match.end()
    return_match = re.search(r"\breturn\s+", source[body_start:])
    if not return_match:
        raise SystemExit("ANIO repair: _tile block has no return statement")
    expression_start = body_start + return_match.end()
    expression_end = _statement_end(source, expression_start)
    if expression_end < 0:
        raise SystemExit("ANIO repair: could not locate _tile return expression end")
    expression = source[expression_start:expression_end].strip()
    wrapped = (
        "NewsCategoryFrame(category: " + article_var + ".category.toString(), "
        "title: " + article_var + ".title.toString(), "
        "content: " + article_var + ".content.toString(), "
        "feedId: " + article_var + ".feedId.toString(), "
        "child: (" + expression + "))"
    )
    return source[:expression_start] + wrapped + source[expression_end:]

news = _wrap_news_tile(news)
news_page.write_text(news)

# Use the same category frame on the assistant's inline search results.
assistant = root / "lib" / "features" / "assistant" / "news_assistant_panel.dart"
assistant_data = assistant.read_text()
if "import '../news/news_category_style.dart';" not in assistant_data:
    assistant_data = assistant_data.replace(
        "import '../news/article_image.dart';",
        "import '../news/article_image.dart';\nimport '../news/news_category_style.dart';",
        1,
    )
# Frame each result preview without changing its tap target or card layout.
if "NewsCategoryFrame(" not in assistant_data:
    old_start = """              child: InkWell(
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ArticlePage(article))),
                borderRadius: BorderRadius.circular(14),
                child: Container(padding: const EdgeInsets.all(8),"""
    new_start = """              child: NewsCategoryFrame(
                category: article.category.toString(),
                title: article.title.toString(),
                content: article.content.toString(),
                feedId: article.feedId.toString(),
                child: InkWell(
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ArticlePage(article))),
                borderRadius: BorderRadius.circular(14),
                child: Container(padding: const EdgeInsets.all(8),"""
    if old_start not in assistant_data:
        raise SystemExit("ANIO repair: assistant result card wrapper pattern not found")
    assistant_data = assistant_data.replace(old_start, new_start, 1)
    old_end = """                  ])),
              )))"""
    new_end = """                  ]))),
              )))"""
    if old_end not in assistant_data:
        raise SystemExit("ANIO repair: assistant result card closing pattern not found")
    assistant_data = assistant_data.replace(old_end, new_end, 1)
assistant.write_text(assistant_data)

category_checks = {
    "main news card category frame": "NewsCategoryFrame(" in news_page.read_text(),
    "assistant search result category frame": "NewsCategoryFrame(" in assistant.read_text(),
    "category style import": "news_category_style.dart" in news_page.read_text(),
}
missing_categories = [name for name, passed in category_checks.items() if not passed]
if missing_categories:
    raise SystemExit("ANIO category frame verification failed: " + ", ".join(missing_categories))

print("ANIO category-aware news frames applied")
