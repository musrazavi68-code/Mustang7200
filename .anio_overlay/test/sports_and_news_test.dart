import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../lib/core/util.dart';
import '../lib/features/sports/sports_data_service.dart';

http.Response jsonResponse(Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('Persian HTML extraction keeps paragraphs and removes scripts', () {
    final text = stripHtml('<p>سلام <b>ایران</b></p><p>خبر دوم</p><script>alert(1)</script>');
    expect(text, contains('سلام ایران'));
    expect(text, contains('خبر دوم'));
    expect(text, isNot(contains('alert')));
  });

  test('Varzesh3 league and standings use current season link from league tabs', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/v2.0/football/leagues') {
        return jsonResponse([{'id': 6, 'name': 'لیگ برتر ایران'}]);
      }
      if (request.url.path == '/v2.0/football/leagues/6') {
        return jsonResponse({
          'id': 6,
          'name': 'لیگ برتر ایران',
          'persianLastModified': '۱۴۰۵/۰۹/۲۰',
          'tabs': [
            {'_links': [{'href': '/v2.0/football/leagues/6/seasons/903038/standing'}]}
          ],
        });
      }
      if (request.url.path == '/v2.0/football/leagues/6/seasons/903038/standing') {
        return jsonResponse({
          'teams': [
            {
              'id': 6, 'name': 'پرسپولیس', 'rank': 1, 'played': 10,
              'wins': 7, 'draws': 2, 'losses': 1, 'goalFor': 20,
              'goalAgainst': 8, 'goalDifference': 12, 'points': 23,
              'countryCode': 'IR',
              'recentMatches': [
                {'resultType': 1}, {'resultType': 3}, {'resultType': 2}
              ],
            }
          ],
        });
      }
      return http.Response('not found', 404);
    });
    final service = SportsDataService(client: client);
    final leagues = await service.loadLeagues('football');
    expect(leagues.single.id, 6);
    final table = await service.loadStandings('football', leagues.single);
    expect(table.groups.single.rows.single.name, 'پرسپولیس');
    expect(table.groups.single.rows.single.points, 23);
    expect(table.groups.single.rows.single.teamId, 6);
    expect(table.groups.single.rows.single.form, 'WDL');
    expect(table.updatedAt, '۱۴۰۵/۰۹/۲۰');
    service.dispose();
  });

  test('volleyball and basketball standings fields are parsed only when supplied', () {
    final volleyball = SportsStandingRow.fromJson({
      'rank': 2, 'name': 'تیم والیبال', 'played': 8, 'wins': 6, 'losses': 2,
      'setsWon': 20, 'setsLost': 9, 'points': 18,
    }, 1);
    expect(volleyball.setsWon, 20);
    expect(volleyball.setsLost, 9);
    expect(volleyball.drawn, isNull);

    final basketball = SportsStandingRow.fromJson({
      'rank': 3, 'name': 'تیم بسکتبال', 'played': 9, 'wins': 5, 'losses': 4,
      'pointsScored': 710, 'pointsConceded': 680, 'points': 14,
    }, 1);
    expect(basketball.totalPointsScored, 710);
    expect(basketball.totalPointsConceded, 680);
    expect(basketball.goalDifference, isNull);
  });

  test('most-read stories and video cards retain source URLs and view labels', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/v1.0/news/archive/most-visited') {
        return jsonResponse({'items': [
          {'id': 77, 'title': 'خبر پربازدید', 'link': 'https://www.varzesh3.com/news/77', 'viewCountHumanReadable': '۱۲ هزار'},
        ]});
      }
      if (request.url.path == '/v1.0/videos') {
        return jsonResponse({'items': [
          {'id': 88, 'title': 'ویدئوی مسابقه', 'viewCountHumanReadable': '۵ هزار'},
        ]});
      }
      if (request.url.path == '/v1.0/news/77') {
        return jsonResponse({'id': 77, 'body': '<p>متن کامل خبر فارسی</p>'});
      }
      return http.Response('not found', 404);
    });
    final service = SportsDataService(client: client);
    final news = await service.loadMostReadNews();
    final videos = await service.loadVideos();
    final fullText = await service.loadArticleText(77);
    expect(fullText, contains('متن کامل خبر فارسی'));
    expect(news.single.views, '۱۲ هزار');
    expect(news.single.url, 'https://www.varzesh3.com/news/77');
    expect(videos.single.type, 'video');
    expect(videos.single.url, 'https://video.varzesh3.com/video/88');
    service.dispose();
  });
}
