import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
const _api='https://web-api.varzesh3.com', _site='https://www.varzesh3.com';
class SportsApiException implements Exception { final String message; const SportsApiException(this.message); @override String toString()=>message; }
class SportsLeague { final int id; final String name; const SportsLeague(this.id,this.name); }
class SportsStandingRow {
 final int rank; final String name; final int? teamId,played,won,drawn,lost,goalsFor,goalsAgainst,goalDifference,points,rankChange,setsWon,setsLost,totalPointsScored,totalPointsConceded;
 final String form; final String? logoUrl,countryCode;
 const SportsStandingRow({required this.rank,required this.name,this.teamId,this.played,this.won,this.drawn,this.lost,this.goalsFor,this.goalsAgainst,this.goalDifference,this.points,this.form='',this.logoUrl,this.countryCode,this.rankChange,this.setsWon,this.setsLost,this.totalPointsScored,this.totalPointsConceded});
 factory SportsStandingRow.fromJson(Map<String,dynamic> j,int fallback) {
  int? n(dynamic v)=>v is num?v.toInt():int.tryParse('$v');
  String? s(List<String> keys){for(final k in keys){final v=j[k];if(v is String&&v.trim().isNotEmpty)return v.trim();}return null;}
  final recent=j['recentMatches'];
  final form=recent is List?recent.map((e){final t=e is Map?e['resultType']:null;return t==1?'W':t==2?'L':t==3?'D':'';}).join():'';
  return SportsStandingRow(rank:n(j['rank'])??fallback,teamId:n(j['id'])??n(j['teamId']),name:s(['name','title','teamName'])??'تیم بدون نام',
   played:n(j['played']),won:n(j['wins']),drawn:n(j['draws']),lost:n(j['losses']),goalsFor:n(j['goalFor']),goalsAgainst:n(j['goalAgainst']),
   goalDifference:n(j['goalDifference']),points:n(j['points']),form:form,logoUrl:s(['logoUrl','logo','imageUrl','image']),
   countryCode:s(['countryCode','countryIso','isoCode']),rankChange:n(j['rankChange'])??n(j['positionChange']),\n   setsWon:n(j['setsWon'])??n(j['setWins'])??n(j['totalSetsWon']),setsLost:n(j['setsLost'])??n(j['setLosses'])??n(j['totalSetsLost']),\n   totalPointsScored:n(j['totalPointsScored'])??n(j['pointsScored'])??n(j['scored']),totalPointsConceded:n(j['totalPointsConceded'])??n(j['pointsConceded'])??n(j['conceded']));
 }
}
class SportsStandingGroup { final String title; final List<SportsStandingRow> rows; const SportsStandingGroup(this.title,this.rows); }
class SportsStandings { final String leagueName; final String? updatedAt; final String pageUrl; final List<SportsStandingGroup> groups; const SportsStandings({required this.leagueName,required this.updatedAt,required this.pageUrl,required this.groups}); }
class SportsMediaItem { final String id,title,url,type; final String? imageUrl,views,publishedAt; const SportsMediaItem({required this.id,required this.title,required this.url,required this.type,this.imageUrl,this.views,this.publishedAt}); }

class SportsDataService {
 SportsDataService({http.Client? client}):_client=client??http.Client();
 final http.Client _client;
 static const sports={'football':'فوتبال','volleyball':'والیبال','basketball':'بسکتبال','futsal':'فوتسال','handball':'هندبال'};
 static const _seeds={'volleyball':33,'basketball':32,'futsal':27,'handball':4};
 Future<dynamic> _get(String path,{Map<String,String>? query}) async {
  final base=Uri.parse(_api);final parsed=Uri.parse(path);final uri=parsed.hasScheme?parsed:(base.resolve(path)).replace(queryParameters:query);
  try {
   final headers=<String,String>{'Accept':'application/json, text/plain, */*','Accept-Language':'fa-IR,fa;q=0.9,en;q=0.8'};
   if(!kIsWeb){headers['Origin']=_site;headers['Referer']='$_site/';}
   final r=await _client.get(uri,headers:headers).timeout(const Duration(seconds:18));
   if(r.statusCode!=200)throw SportsApiException('سرویس ورزش سه پاسخ HTTP ${r.statusCode} داد.');
   return jsonDecode(utf8.decode(r.bodyBytes));
  } on SportsApiException { rethrow; } catch(e){throw SportsApiException('دریافت اطلاعات ورزشی ناموفق بود: $e');}
 }
 Future<List<SportsLeague>> loadLeagues(String sport) async {
  dynamic data;
  if(sport=='football'){data=await _get('/v2.0/football/leagues');}
  else {final seed=_seeds[sport];if(seed==null)throw const SportsApiException('این رشته پشتیبانی نمی‌شود.');final v=await _get('/v2.0/$sport/leagues/$seed');data=v is Map?v['leagues']:null;}
  if(data is! List)throw const SportsApiException('فهرست لیگ‌ها در پاسخ منبع وجود ندارد.');
  final out=<SportsLeague>[];
  for(final x in data){if(x is! Map)continue;final raw=x['id'];final id=raw is num?raw.toInt():int.tryParse('$raw');final name=(x['name']??x['title']??'').toString().trim();if(id!=null&&name.isNotEmpty)out.add(SportsLeague(id,name));}
  if(out.isEmpty)throw const SportsApiException('لیگی برای این رشته دریافت نشد.');return out;
 }
 Future<SportsStandings> loadStandings(String sport,SportsLeague league) async {
  final view=await _get('/v2.0/$sport/leagues/${league.id}');
  if(view is! Map)throw const SportsApiException('ساختار صفحه لیگ معتبر نیست.');
  String? href;final tabs=view['tabs'];
  if(tabs is List){for(final tab in tabs){if(tab is! Map||tab['_links'] is! List)continue;for(final link in tab['_links'] as List){if(link is! Map)continue;final u=(link['href']??'').toString();if(RegExp(r'/(standing(/live)?|multi-standing)$').hasMatch(u)){href=u;break;}}if(href!=null)break;}}
  if(href==null)throw const SportsApiException('جدول رده‌بندی برای این لیگ در منبع پیدا نشد.');
  final data=await _get(href);final groups=<SportsStandingGroup>[];
  List<SportsStandingRow> rows(dynamic list){if(list is! List)return const [];return [for(var i=0;i<list.length;i++)if(list[i] is Map)SportsStandingRow.fromJson(Map<String,dynamic>.from(list[i] as Map),i+1)];}
  if(data is Map&&data['standings'] is List){for(final g in data['standings'] as List){if(g is Map)groups.add(SportsStandingGroup((g['title']??'گروه').toString(),rows(g['teams'])));}}
  else if(data is Map){groups.add(SportsStandingGroup('جدول اصلی',rows(data['teams'])));}
  if(groups.every((g)=>g.rows.isEmpty))throw const SportsApiException('جدول دریافت شد اما ردیف قابل‌نمایشی نداشت.');
  final raw=view['link'];final page=raw is String&&raw.startsWith('http')?raw:'$_site/league/${league.id}';
  return SportsStandings(leagueName:(view['name']??league.name).toString(),updatedAt:view['persianLastModified']?.toString(),pageUrl:page,groups:groups);
 }
 Future<String?> loadArticleText(int newsId) async {
  final payload=await _get('/v1.0/news/$newsId');
  if(payload is! Map)return null;
  final body=payload['body']??payload['text']??payload['shortDescription'];
  if(body==null)return null;
  final value=body.toString().trim();
  return value.isEmpty?null:value;
 }
 Future<List<SportsMediaItem>> loadMostReadNews({int take=8}) async {
  final d=await _get('/v1.0/news/archive/most-visited',query:{'skip':'0','take':'$take'});final items=d is Map?d['items']:null;if(items is! List)return const [];
  return [for(final x in items)if(x is Map&&x['id']!=null)SportsMediaItem(id:'${x['id']}',title:(x['title']??'خبر ورزشی').toString(),url:_safe(x['link'])??'$_site/news/${x['id']}',type:'news',imageUrl:_image(x),views:x['viewCountHumanReadable']?.toString(),publishedAt:x['persianPublishedOn']?.toString())];
 }
 Future<List<SportsMediaItem>> loadVideos({int take=8}) async {
  final d=await _get('/v1.0/videos',query:{'skip':'0','take':'$take'});final items=d is Map?d['items']:null;if(items is! List)return const [];
  return [for(final x in items)if(x is Map&&x['id']!=null)SportsMediaItem(id:'${x['id']}',title:(x['title']??'ویدئوی ورزشی').toString(),url:'https://video.varzesh3.com/video/${x['id']}',type:'video',imageUrl:_image(x),views:x['viewCountHumanReadable']?.toString(),publishedAt:x['persianPublishedOn']?.toString())];
 }
 String? _image(Map x){for(final k in const ['thumbnailUrl','thumbnail','poster','imageUrl','image','cover']){final u=_safe(x[k]);if(u!=null)return u;}return null;}
 String? _safe(dynamic v){if(v is! String||v.trim().isEmpty)return null;final u=Uri.tryParse(v.trim());if(u==null||!{'http','https'}.contains(u.scheme))return null;return u.toString();}
 void dispose()=>_client.close();
}
