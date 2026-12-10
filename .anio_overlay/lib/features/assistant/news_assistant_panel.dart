import 'package:flutter/material.dart';
import '../news/article_image.dart';
import '../news/news_category_style.dart';
import '../news/article_page.dart';
import '../news/news_service.dart';

class NewsAssistantPanel extends StatefulWidget {
  const NewsAssistantPanel({super.key});
  @override
  State<NewsAssistantPanel> createState() => _NewsAssistantPanelState();
}

class _NewsAssistantPanelState extends State<NewsAssistantPanel>
    with SingleTickerProviderStateMixin {
  final _query = TextEditingController();
  late final AnimationController _motion = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  String _normalise(String value) => value.toLowerCase()
      .replaceAll('ي', 'ی').replaceAll('ك', 'ک')
      .replaceAll(RegExp(r'[ًٌٍَُِّْـ]'), '')
      .replaceAll(RegExp(r'[^\u0600-\u06FF\w# ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  List<dynamic> _search() {
    final raw = _normalise(_query.text);
    if (raw.isEmpty) return const [];
    final query = raw.replaceAll('#', '');
    const ignored = {'خبر','اخبار','درباره','آخرین','همه','مورد','های','را','از','در'};
    final terms = query.split(RegExp(r'\s+'))
        .where((x) => x.length > 1 && !ignored.contains(x)).toSet();
    final scored = <({dynamic article, int score})>[];
    for (final article in newsService.articles) {
      final title = _normalise(article.title.toString());
      final body = _normalise(article.content.toString());
      final category = _normalise(article.category.toString());
      final source = _normalise(article.feedId.toString());
      final all = '$title $body $category $source';
      var score = all.contains(query) ? 8 : 0;
      for (final term in terms) {
        if (title.contains(term)) score += 5;
        if (body.contains(term)) score += 2;
        if (category.contains(term) || source.contains(term)) score += 1;
      }
      if (score > 0) scored.add((article: article, score: score));
    }
    scored.sort((a,b) => b.score != a.score ? b.score.compareTo(a.score)
        : b.article.published.compareTo(a.article.published));
    return scored.take(30).map((x) => x.article).toList();
  }

  @override
  void dispose() { _query.dispose(); _motion.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final results = _search();
    final hasQuery = _query.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF102A49),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF3D78B0))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          AnimatedBuilder(animation: _motion, builder: (context, child) =>
            Transform.translate(offset: Offset(0, -3 * _motion.value),
              child: Transform.rotate(angle: (_motion.value - .5) * .08, child: child)),
            child: Container(width: 76, height: 76,
              decoration: BoxDecoration(color: const Color(0xFFBFE8FF),
                borderRadius: BorderRadius.circular(25),
                boxShadow: const [BoxShadow(color: Color(0x4427B9F2), blurRadius: 18)]),
              child: Stack(alignment: Alignment.center, children: [
                const Icon(Icons.smart_toy_rounded, size: 58, color: Color(0xFF12304D)),
                Positioned(top: 25, child: Row(children: [
                  _eye(), const SizedBox(width: 10), _eye(),
                ])),
              ]))),
          const SizedBox(width: 13),
          Expanded(child: Container(padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEAF7FF),
              borderRadius: BorderRadius.circular(18)),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('چه کمکی می‌توانم بکنم؟',
                style: TextStyle(color: Color(0xFF12304D), fontWeight: FontWeight.w900)),
              SizedBox(height: 4),
              Text('من راهنمای اپ هستم؛ سؤال بپرس یا با #موضوع جست‌وجو کن.',
                style: TextStyle(color: Color(0xFF45627A), fontSize: 11, height: 1.5)),
            ]))),
        ]),
        const SizedBox(height: 14),
        TextField(controller: _query, textDirection: TextDirection.rtl,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => setState(() {}),
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(hintText: 'مثلاً اخبار بنز یا #بنز',
            hintStyle: const TextStyle(color: Color(0xFF91AFCB), fontSize: 12),
            prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF8DD5FF)),
            suffixIcon: IconButton(onPressed: () { _query.clear(); setState(() {}); },
              icon: const Icon(Icons.close_rounded, color: Colors.white54)),
            filled: true, fillColor: const Color(0xFF081B31),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17),
              borderSide: BorderSide.none))),
        if (!hasQuery) ...[
          const SizedBox(height: 8),
          const Text('نمونه جست‌وجو: #بنز  •  #فوتبال  •  #فناوری',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF9AB6D2), fontSize: 10)),
        ] else ...[
          const SizedBox(height: 10),
          Text('${results.length} خبر مرتبط از منابع دریافت‌شده',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Color(0xFF8DD5FF), fontSize: 11,
              fontWeight: FontWeight.w700)),
          if (results.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('خبری با این عبارت در خبرهای دریافت‌شده پیدا نشد. منابع را به‌روزرسانی کن.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12)))
          else
            ...results.take(6).map((article) => Padding(
              padding: const EdgeInsets.only(top: 9),
              child: NewsCategoryFrame(
                category: article.category.toString(),
                title: article.title.toString(),
                content: article.content.toString(),
                feedId: article.feedId.toString(),
                child: InkWell(
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ArticlePage(article))),
                borderRadius: BorderRadius.circular(14),
                child: Container(padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFF17385B),
                    borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(9),
                      child: SizedBox(width: 64, height: 54,
                        child: ArticleImage(imageUrl: article.image as String?,
                          articleUrl: article.link as String))),
                    const SizedBox(width: 9),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(article.title.toString(), maxLines: 2,
                          overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl,
                          style: const TextStyle(color: Colors.white, fontSize: 11,
                            fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(article.feedId.toString(),
                          style: const TextStyle(color: Color(0xFF8DD5FF), fontSize: 9)),
                      ])),
                    const Icon(Icons.chevron_left_rounded, color: Colors.white54),
                  ]))),
              )))
        ],
      ]),
    );
  }

  Widget _eye() => Container(width: 9, height: 12,
    decoration: BoxDecoration(color: const Color(0xFF12304D),
      borderRadius: BorderRadius.circular(8)));
}
