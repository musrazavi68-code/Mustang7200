import 'package:flutter/material.dart';

/// Stable visual taxonomy for ANIO news cards.
/// Explicit feed categories take precedence; content scoring is only a fallback.
class NewsCategoryStyle {
  final String key;
  final String label;
  final Color color;

  const NewsCategoryStyle(this.key, this.label, this.color);

  static const sports = NewsCategoryStyle('sports', 'ورزشی', Color(0xFFB7FF24));
  static const technology = NewsCategoryStyle('technology', 'فناوری', Color(0xFF27E3C2));
  static const culture = NewsCategoryStyle('culture', 'فرهنگی و هنری', Color(0xFFB77BFF));
  static const politics = NewsCategoryStyle('politics', 'سیاسی', Color(0xFF080B12));
  static const social = NewsCategoryStyle('social', 'اجتماعی', Color(0xFFFFD52A));
  static const jobs = NewsCategoryStyle('jobs', 'استخدامی', Color(0xFFF2F6FF));
  static const economy = NewsCategoryStyle('economy', 'اقتصادی', Color(0xFFFFA64D));
  static const health = NewsCategoryStyle('health', 'سلامت', Color(0xFFFF7185));
  static const science = NewsCategoryStyle('science', 'علمی', Color(0xFF7C9CFF));
  static const entertainment = NewsCategoryStyle('entertainment', 'سرگرمی', Color(0xFFFF7BC8));
  static const environment = NewsCategoryStyle('environment', 'محیط زیست', Color(0xFF7ED957));
  static const international = NewsCategoryStyle('international', 'بین‌الملل', Color(0xFF9BAFC8));
  static const general = NewsCategoryStyle('general', 'عمومی', Color(0xFF55B8FF));

  static const List<NewsCategoryStyle> all = [
    sports, technology, culture, politics, social, jobs, economy, health,
    science, entertainment, environment, international, general,
  ];

  static String _normalise(String value) => value
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ۀ', 'ه')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'[ًٌٍَُِّْـ]'), '')
      .replaceAll(RegExp(r'[^\u0600-\u06FFa-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static const Map<String, List<String>> _aliases = {
    'sports': ['ورزشی', 'ورزش', 'sports', 'sport', 'football', 'soccer', 'فوتبال', 'فوتسال', 'والیبال', 'بسکتبال'],
    'technology': ['فناوری', 'تکنولوژی', 'دیجیتال', 'هوش مصنوعی', 'نرم افزار', 'سخت افزار', 'موبایل', 'اینترنت', 'technology', 'tech', 'ai'],
    'culture': ['فرهنگی', 'فرهنگ', 'هنر', 'هنری', 'سینما', 'موسیقی', 'کتاب', 'تئاتر', 'culture', 'arts'],
    'politics': ['سیاسی', 'سیاست', 'دولت', 'مجلس', 'انتخابات', 'دیپلماسی', 'politics', 'government', 'election'],
    'social': ['اجتماعی', 'جامعه', 'شهری', 'حوادث', 'آسیب اجتماعی', 'social', 'society', 'community'],
    'jobs': ['استخدامی', 'استخدام', 'کاریابی', 'فرصت شغلی', 'بازار کار', 'jobs', 'careers', 'employment'],
    'economy': ['اقتصادی', 'اقتصاد', 'بورس', 'بازار', 'ارز', 'بانک', 'تورم', 'economy', 'business', 'finance', 'market'],
    'health': ['سلامت', 'پزشکی', 'درمان', 'بهداشت', 'بیمارستان', 'health', 'medical'],
    'science': ['علمی', 'علم', 'پژوهش', 'دانشگاه', 'فضا', 'نجوم', 'science', 'research', 'education'],
    'entertainment': ['سرگرمی', 'طنز', 'چهره ها', 'تلویزیون', 'شو', 'entertainment'],
    'environment': ['محیط زیست', 'آلودگی', 'اقلیم', 'آب و هوا', 'طبیعت', 'environment', 'climate'],
    'international': ['بین الملل', 'جهان', 'خارجی', 'منطقه', 'world', 'international', 'global'],
  };

  static const Map<String, List<String>> _keywords = {
    'sports': ['مسابقه', 'لیگ', 'قهرمان', 'گل', 'بازیکن', 'مربی', 'تیم ملی', 'ورزشکار', 'فدراسیون', 'والیبال', 'بسکتبال', 'فوتبال', 'فوتسال'],
    'technology': ['فناوری', 'هوش مصنوعی', 'گوشی', 'موبایل', 'پردازنده', 'نرم افزار', 'سخت افزار', 'اپلیکیشن', 'اینترنت', 'ربات', 'تراشه', 'سایبری'],
    'culture': ['فیلم', 'سینما', 'بازیگر', 'کارگردان', 'نمایشگاه', 'هنرمند', 'کتاب', 'نویسنده', 'موسیقی', 'کنسرت', 'تئاتر'],
    'politics': ['رئیس جمهور', 'وزیر', 'مجلس', 'دولت', 'انتخابات', 'تحریم', 'مذاکره', 'سیاست خارجی', 'مصوبه', 'سفیر'],
    'social': ['جامعه', 'شهروند', 'شهرداری', 'مدرسه', 'دانش آموز', 'خانواده', 'حادثه', 'آتش سوزی', 'ترافیک', 'خدمات شهری'],
    'jobs': ['استخدام', 'آگهی شغلی', 'فرصت شغلی', 'حقوق و دستمزد', 'کارمند', 'نیروی کار', 'کاریابی', 'مصاحبه شغلی'],
    'economy': ['اقتصاد', 'تورم', 'بورس', 'سهام', 'دلار', 'طلا', 'قیمت', 'بانک مرکزی', 'صادرات', 'واردات', 'بازار'],
    'health': ['سلامت', 'بیماری', 'درمان', 'دارو', 'پزشک', 'بیمارستان', 'واکسیناسیون', 'بهداشت'],
    'science': ['پژوهش', 'دانشمند', 'آزمایشگاه', 'اکتشاف', 'نجوم', 'فضاپیما', 'دانشگاه', 'علمی'],
    'entertainment': ['سرگرمی', 'طنز', 'تلویزیون', 'سلبریتی', 'مسابقه تلویزیونی'],
    'environment': ['محیط زیست', 'آلودگی هوا', 'خشکسالی', 'بارندگی', 'اقلیم', 'جنگل', 'حیات وحش'],
    'international': ['سازمان ملل', 'کاخ سفید', 'اتحادیه اروپا', 'خاورمیانه', 'کشورهای جهان', 'روابط خارجی'],
  };

  static bool _containsPhrase(String text, String phrase) =>
      (' $text ').contains(' $phrase ');

  static NewsCategoryStyle forArticle({
    required String category,
    required String title,
    required String content,
    required String feedId,
  }) {
    final explicit = _normalise(category);
    for (final style in all.where((item) => item.key != 'general')) {
      final aliases = _aliases[style.key]!;
      if (aliases.any((alias) {
        final needle = _normalise(alias);
        return explicit == needle || _containsPhrase(explicit, needle);
      })) return style;
    }

    final titleText = _normalise(title);
    final bodyText = _normalise(content);
    final sourceText = _normalise(feedId);
    final scores = <String, int>{};
    for (final entry in _keywords.entries) {
      var score = 0;
      for (final keyword in entry.value) {
        final needle = _normalise(keyword);
        if (needle.isEmpty) continue;
        if (_containsPhrase(titleText, needle)) score += 4;
        if (_containsPhrase(bodyText, needle)) score += 1;
        if (_containsPhrase(sourceText, needle)) score += 2;
      }
      scores[entry.key] = score;
    }
    final ranked = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (ranked.isNotEmpty && ranked.first.value >= 4 &&
        (ranked.length == 1 || ranked.first.value > ranked[1].value)) {
      return all.firstWhere((style) => style.key == ranked.first.key);
    }
    return general;
  }
}

/// Thin, accessible category outline around an existing news card.
class NewsCategoryFrame extends StatelessWidget {
  final String category;
  final String title;
  final String content;
  final String feedId;
  final Widget child;

  const NewsCategoryFrame({
    super.key,
    required this.category,
    required this.title,
    required this.content,
    required this.feedId,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final style = NewsCategoryStyle.forArticle(
      category: category,
      title: title,
      content: content,
      feedId: feedId,
    );
    final radius = BorderRadius.circular(18);
    return Container(
      padding: const EdgeInsets.all(1.25),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: style.color, width: 1.25),
        boxShadow: [
          BoxShadow(
            color: (style.key == 'politics' ? Colors.white : style.color).withOpacity(0.16),
            blurRadius: 7,
            spreadRadius: 0.15,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: child,
      ),
    );
  }
}
