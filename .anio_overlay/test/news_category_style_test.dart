import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/features/news/news_category_style.dart';

void main() {
  group('ANIO news category frames', () {
    test('explicit feed categories take precedence', () {
      expect(NewsCategoryStyle.forArticle(
        category: 'ورزشی', title: 'خبر فناوری', content: '', feedId: 'general',
      ).key, 'sports');
      expect(NewsCategoryStyle.forArticle(
        category: 'فناوری', title: 'مسابقه فوتبال', content: '', feedId: 'sports',
      ).key, 'technology');
    });

    test('Arabic yeh and kaf variants normalize to the same category', () {
      expect(NewsCategoryStyle.forArticle(
        category: 'ورزشي', title: '', content: '', feedId: '',
      ).key, 'sports');
      expect(NewsCategoryStyle.forArticle(
        category: 'فناوري', title: '', content: '', feedId: '',
      ).key, 'technology');
    });

    test('content fallback distinguishes main requested categories', () {
      final cases = <String, Map<String, String>>{
        'sports': {'title': 'پیروزی تیم ملی در مسابقه فوتبال', 'body': 'گل و لیگ'},
        'technology': {'title': 'معرفی تراشه و گوشی هوشمند', 'body': 'فناوری و نرم افزار'},
        'culture': {'title': 'اکران فیلم تازه در سینما', 'body': 'بازیگر و کارگردان'},
        'politics': {'title': 'تصمیم تازه دولت و مجلس', 'body': 'وزیر و انتخابات'},
        'social': {'title': 'حادثه شهری و خدمات شهروندی', 'body': 'جامعه و شهرداری'},
        'jobs': {'title': 'آگهی استخدام و فرصت شغلی', 'body': 'کاریابی و حقوق'},
      };
      for (final entry in cases.entries) {
        final style = NewsCategoryStyle.forArticle(
          category: 'عمومی',
          title: entry.value['title']!,
          content: entry.value['body']!,
          feedId: 'generic',
        );
        expect(style.key, entry.key);
      }
    });

    test('unclassified stories use a readable general-news frame', () {
      final style = NewsCategoryStyle.forArticle(
        category: 'عمومی', title: 'اطلاعیه کوتاه', content: 'متن خبر',
        feedId: 'feed-x',
      );
      expect(style.key, 'general');
      expect(style.color, isA<Color>());
    });
  });
}
