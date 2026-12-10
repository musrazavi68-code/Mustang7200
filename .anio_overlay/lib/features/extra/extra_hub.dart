import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../news/article_page.dart';
import '../news/news_models.dart';
import '../news/news_service.dart';
import '../sports/sports_hub_page.dart';

const navy = Color(0xFF10233D);
class ExtraHubPage extends StatelessWidget {
  const ExtraHubPage({super.key});
  @override Widget build(BuildContext context) {
    final entries = <(String, IconData, Widget)>[
      ('آب‌وهوا', Icons.cloud, const WeatherPage()),
      ('منچ دونفره', Icons.casino, const LudoPage()),
      ('پیانوی مجازی', Icons.piano, const PianoPage()),
      ('مدیریت منابع خبری', Icons.rss_feed, const FeedManagerPage()),
      ('فرهنگ و هنر', Icons.palette, const PortalPage(kind: 'art')),
      ('استخدام', Icons.work, const PortalPage(kind: 'jobs')),
      ('ویدئو و فناوری', Icons.play_circle, const PortalPage(kind: 'video')),
      ('جداول و رده‌بندی ورزشی', Icons.emoji_events, const SportsHubPage()),
    ];
    return Scaffold(appBar: AppBar(title: const Text('امکانات ANIO')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(22)), child: const Text('همه‌چیز در یک‌جا؛ ابزارها و سرگرمی‌های ANIO', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))),
      const SizedBox(height: 12),
      for (final e in entries) Card(child: ListTile(leading: CircleAvatar(child: Icon(e.$2)), title: Text(e.$1), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => e.$3)))),
    ]));
  }
}

class WeatherPage extends StatefulWidget { const WeatherPage({super.key}); @override State<WeatherPage> createState()=>_WeatherPageState(); }
class _WeatherPageState extends State<WeatherPage> {
  final cities=['تهران','مشهد','اصفهان','شیراز','تبریز','رشت','اهواز','کرمان','یزد','قم','ساری','بندرعباس'];
  String city='تهران'; Map<String,dynamic>? weather; bool busy=false; String? error;
  Future<void> load() async {
    setState(() { busy=true; error=null; });
    try {
      final g=await http.get(Uri.https('geocoding-api.open-meteo.com','/v1/search',{'name':city,'count':'1','language':'fa','format':'json'})).timeout(const Duration(seconds:15));
      final found=(jsonDecode(g.body)['results'] as List? ?? []);
      if(found.isEmpty) throw Exception('شهر پیدا نشد');
      final p=found.first;
      final r=await http.get(Uri.https('api.open-meteo.com','/v1/forecast',{'latitude':'${p['latitude']}','longitude':'${p['longitude']}','current':'temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,wind_speed_10m','hourly':'temperature_2m,precipitation_probability','daily':'temperature_2m_max,temperature_2m_min,precipitation_probability_max','timezone':'auto','forecast_days':'7'})).timeout(const Duration(seconds:20));
      if(r.statusCode!=200) throw Exception('خطای سرویس');
      weather=jsonDecode(r.body);
    } catch(e) { error='دریافت اطلاعات ناموفق بود: $e'; }
    finally { if(mounted) setState(()=>busy=false); }
  }
  @override void initState(){super.initState();load();}
  @override Widget build(BuildContext context) {
    final c=weather?['current'] as Map<String,dynamic>?;
    final h=weather?['hourly'] as Map<String,dynamic>?;
    final d=weather?['daily'] as Map<String,dynamic>?;
    return Scaffold(appBar:AppBar(title:const Text('آب‌وهوای شهرها')),body:ListView(padding:const EdgeInsets.all(16),children:[
      DropdownButtonFormField<String>(value:city,decoration:const InputDecoration(labelText:'انتخاب شهر',border:OutlineInputBorder()),items:[for(final x in cities)DropdownMenuItem(value:x,child:Text(x))],onChanged:(v){if(v!=null){setState(()=>city=v);load();}}),
      if(busy) const Center(child:CircularProgressIndicator()),
      if(error!=null) Text(error!,style:const TextStyle(color:Colors.red)),
      if(c!=null) Container(margin:const EdgeInsets.symmetric(vertical:12),padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(city,style:const TextStyle(color:Colors.white70)),Text('${c['temperature_2m']}°',style:const TextStyle(color:Colors.white,fontSize:48,fontWeight:FontWeight.w900)),
        Text('احساسی ${c['apparent_temperature']}° • رطوبت ${c['relative_humidity_2m']}٪',style:const TextStyle(color:Colors.white)),
        Text('باد ${c['wind_speed_10m']} کیلومتر/ساعت • بارش ${c['precipitation']} میلی‌متر',style:const TextStyle(color:Colors.white70))])),
      if(h!=null) const Text('پیش‌بینی ساعتی',style:TextStyle(fontWeight:FontWeight.w900)),
      if(h!=null) SizedBox(height:88,child:ListView(scrollDirection:Axis.horizontal,children:[for(var i=0;i<min(12,(h['time'] as List).length);i++)Container(width:82,margin:const EdgeInsets.all(5),padding:const EdgeInsets.all(7),decoration:BoxDecoration(color:Colors.lightBlue.withOpacity(.15),borderRadius:BorderRadius.circular(12)),child:Column(children:[Text((h['time'][i] as String).substring(11,16)),Text('${h['temperature_2m'][i]}°'),Text('بارش ${h['precipitation_probability'][i]}٪',style:const TextStyle(fontSize:10))]))])),
      if(d!=null) const Text('پیش‌بینی هفتگی',style:TextStyle(fontWeight:FontWeight.w900)),
      if(d!=null) for(var i=0;i<(d['time'] as List).length;i++) ListTile(dense:true,title:Text(d['time'][i]),subtitle:Text('بارش ${d['precipitation_probability_max'][i]}٪'),trailing:Text('${d['temperature_2m_min'][i]}° تا ${d['temperature_2m_max'][i]}°')),
      const Divider(),const Text('منبع: Open-Meteo؛ پیش‌بینی مدل است و داده رسمی ایستگاه سازمان هواشناسی ایران نیست.',style:TextStyle(fontSize:11,color:Colors.grey)),
      TextButton(onPressed:()=>launchUrl(Uri.parse('https://www.irimo.ir/far/index.php')),child:const Text('وب‌سایت سازمان هواشناسی ایران')),
    ]));
  }
}

class LudoPage extends StatefulWidget { const LudoPage({super.key}); @override State<LudoPage> createState()=>_LudoPageState(); }
class _LudoPageState extends State<LudoPage> {
  int red = 0, blue = 0, turn = 0, dice = 1;
  bool ai = true, busy = false;
  final rng = Random();

  int _humanRoll() => rng.nextInt(6) + 1;

  // Gentle catch-up weighting for the first adaptive opponent prototype.
  int _aiRoll() {
    final behindBy = red - blue;
    if (behindBy >= 8 && rng.nextInt(5) == 0) return 6;
    return _humanRoll();
  }

  Future<void> roll() async {
    if (busy || red >= 30 || blue >= 30 || (ai && turn == 1)) return;
    setState(() => busy = true);

    final playerRoll = _humanRoll();
    if (!mounted) return;
    setState(() {
      dice = playerRoll;
      if (turn == 0) {
        red = min(30, red + playerRoll);
      } else {
        blue = min(30, blue + playerRoll);
      }
      if (playerRoll != 6) turn = turn == 0 ? 1 : 0;
    });

    // In human-vs-human mode the next player rolls manually.
    // In AI mode, the opponent completes its turn here, including a six bonus.
    if (ai && red < 30 && turn == 1) {
      do {
        await Future.delayed(const Duration(milliseconds: 550));
        if (!mounted) return;
        final aiRoll = _aiRoll();
        setState(() {
          dice = aiRoll;
          blue = min(30, blue + aiRoll);
          if (aiRoll != 6) turn = 0;
        });
      } while (mounted && ai && turn == 1 && red < 30 && blue < 30);
    }

    if (mounted) setState(() => busy = false);
  }

  Widget track(String name, int value, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$name  $value/30', style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: value / 30,
            minHeight: 16,
            color: color,
            backgroundColor: Colors.white12,
          ),
        ],
      );
  Widget _board() => Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 5,
          runSpacing: 5,
          children: [
            for (var cell = 1; cell <= 30; cell++)
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cell % 5 == 0 ? const Color(0xFF254B70) : const Color(0xFF193653),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white24),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text('$cell', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    if (red == cell || blue == cell)
                      Align(
                        alignment: red == cell && blue == cell ? Alignment.topCenter : Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (red == cell) const CircleAvatar(radius: 8, backgroundColor: Colors.redAccent),
                            if (red == cell && blue == cell) const SizedBox(width: 2),
                            if (blue == cell) const CircleAvatar(radius: 8, backgroundColor: Colors.lightBlueAccent),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('منچ دونفره')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SwitchListTile(
              title: const Text('حریف هوشمند تطبیقی (آزمایشی)'),
              subtitle: const Text('خاموش: بازی دونفره روی یک دستگاه'),
              value: ai,
              onChanged: busy ? null : (value) => setState(() {
                ai = value;
                turn = 0;
              }),
            ),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Text(
                    red >= 30 || blue >= 30
                        ? 'پایان بازی'
                        : 'نوبت ${turn == 0 ? 'قرمز' : (ai ? 'هوش مصنوعی' : 'آبی')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  track('بازیکن قرمز', red, Colors.redAccent),
                  const SizedBox(height: 15),
                  track(ai ? 'هوش مصنوعی' : 'بازیکن آبی', blue, Colors.lightBlueAccent),
                  const SizedBox(height: 14),
                  _board(),
                  const SizedBox(height: 18),
                  Text('🎲 $dice', style: const TextStyle(color: Colors.white, fontSize: 34)),
                  FilledButton(
                    onPressed: busy || red >= 30 || blue >= 30 || (ai && turn == 1)
                        ? null
                        : roll,
                    child: Text(busy ? 'در حال بازی...' : 'پرتاب تاس'),
                  ),
                  if (red >= 30 || blue >= 30)
                    Text(
                      red >= 30 ? 'بازیکن قرمز برنده شد!' : (ai ? 'هوش مصنوعی برنده شد!' : 'بازیکن آبی برنده شد!'),
                      style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                    ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                              red = 0;
                              blue = 0;
                              turn = 0;
                              dice = 1;
                            }),
                    child: const Text('شروع دوباره', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
            const Text(
              'این نسخه مسیر امتیازی ۳۰ خانه‌ای است. نوبت‌دهی و تاس اضافه در حالت حریف هوشمند اصلاح شده؛ تخته کامل منچ، چهار مهره، برخوردها و قوانین استاندارد هنوز در مرحله تکمیل هستند.',
              style: TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      );
}

class PianoPage extends StatefulWidget { const PianoPage({super.key}); @override State<PianoPage> createState()=>_PianoPageState(); }
class _PianoPageState extends State<PianoPage> {
  final player=AudioPlayer(); final hz=[261.63,293.66,329.63,349.23,392.0,440.0,493.88,523.25]; final names=['دو','رِ','می','فا','سُل','لا','سی','دو']; String label='یک کلید را لمس کن';
  Uint8List wav(double f){const rate=22050,n=8820;final b=ByteData(44+n*2);void u16(int o,int v)=>b.setUint16(o,v,Endian.little);void u32(int o,int v)=>b.setUint32(o,v,Endian.little);for(var i=0;i<4;i++){b.setUint8(i,'RIFF'.codeUnitAt(i));b.setUint8(8+i,'WAVE'.codeUnitAt(i));b.setUint8(12+i,'fmt '.codeUnitAt(i));b.setUint8(36+i,'data'.codeUnitAt(i));}u32(4,36+n*2);u32(16,16);u16(20,1);u16(22,1);u32(24,rate);u32(28,rate*2);u16(32,2);u16(34,16);u32(40,n*2);for(var i=0;i<n;i++){final t=i/rate;final env=min(1.0,min(t/.02,(.4-t)/.07));b.setInt16(44+i*2,(sin(2*pi*f*t)*env*.35*32767).round(),Endian.little);}return b.buffer.asUint8List();}
  Future<void> play(int i)async{setState(()=>label='نت ${names[i]}');await player.stop();await player.play(BytesSource(wav(hz[i])));}
  @override void dispose(){player.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('پیانوی مجازی')),body:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
    Text(label,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),const SizedBox(height:20),
    Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[for(var i=0;i<8;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:Material(color:i==0||i==7?const Color(0xFFFFD88A):Colors.white,elevation:4,borderRadius:BorderRadius.circular(8),child:InkWell(onTap:()=>play(i),child:Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.only(bottom:16),child:Text(names[i],style:const TextStyle(color:navy,fontWeight:FontWeight.bold))))))))])),
    const Text('صدای نت‌ها روی دستگاه تولید می‌شود؛ نیازی به اینترنت نیست.',style:TextStyle(color:Colors.grey,fontSize:11)),
  ])));
}

class FeedManagerPage extends StatefulWidget { const FeedManagerPage({super.key}); @override State<FeedManagerPage> createState()=>_FeedManagerPageState(); }
class _FeedManagerPageState extends State<FeedManagerPage> {
  final title=TextEditingController(),url=TextEditingController(),category=TextEditingController(text:'عمومی');
  Future<void> add()async{
    final u=Uri.tryParse(url.text.trim());
    if(title.text.trim().isEmpty||u==null||!u.hasAuthority||!['http','https'].contains(u.scheme)){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('نام و نشانی معتبر http یا https وارد کن.')));
      return;
    }
    if(newsService.feeds.any((feed)=>feed.url==u.toString())){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('این منبع قبلاً اضافه شده است.')));
      return;
    }
    await newsService.addFeed(Feed('custom_${DateTime.now().millisecondsSinceEpoch}',title.text.trim(),u.toString(),category.text.trim()));
    title.clear();url.clear();
    if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('منبع اضافه شد. برای بررسی، بروزرسانی را اجرا کن.')));
  }
  Future<void> _edit(Feed f) async {
    final t=TextEditingController(text:f.title), u=TextEditingController(text:f.url), cat=TextEditingController(text:f.category);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('ویرایش منبع'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:t,decoration:const InputDecoration(labelText:'نام')),TextField(controller:u,decoration:const InputDecoration(labelText:'نشانی RSS/Atom')),TextField(controller:cat,decoration:const InputDecoration(labelText:'دسته‌بندی'))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('ذخیره'))]));
    if(ok==true){final parsed=Uri.tryParse(u.text.trim());if(parsed!=null&&parsed.hasAuthority){final i=newsService.feeds.indexOf(f);if(i>=0){newsService.feeds[i]=Feed(f.id,t.text.trim(),parsed.toString(),cat.text.trim());await newsService.save();if(mounted)setState(() {});}}}
    t.dispose();u.dispose();cat.dispose();
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('مدیریت منابع خبری')),body:ListenableBuilder(listenable:newsService,builder:(context,_)=>ListView(padding:const EdgeInsets.all(14),children:[
    Text('منابع فعال: ${newsService.feeds.length}',style:const TextStyle(fontWeight:FontWeight.bold)),
    for(final f in newsService.feeds)Card(child:ListTile(
      leading: Icon(newsService.feedErrors.containsKey(f.id) ? Icons.error_outline_rounded : newsService.successfulFeeds.contains(f.id) ? Icons.check_circle_outline_rounded : Icons.rss_feed_rounded,
        color: newsService.feedErrors.containsKey(f.id) ? Colors.orange : newsService.successfulFeeds.contains(f.id) ? Colors.green : null),
      title:Text(f.title),
      subtitle:Text('${f.category} • ${newsService.feedErrors[f.id] ?? (newsService.successfulFeeds.contains(f.id) ? 'دریافت موفق' : 'هنوز بررسی نشده')}\n${f.url}',maxLines:3,overflow:TextOverflow.ellipsis),
      trailing:Wrap(children:[IconButton(icon:const Icon(Icons.edit_outlined),onPressed:()=>_edit(f)),IconButton(icon:const Icon(Icons.delete_outline,color:Colors.red),onPressed:()=>newsService.removeFeed(f))]))),
    const Divider(),TextField(controller:title,decoration:const InputDecoration(labelText:'نام منبع')),TextField(controller:url,decoration:const InputDecoration(labelText:'آدرس RSS/Atom'),keyboardType:TextInputType.url),TextField(controller:category,decoration:const InputDecoration(labelText:'دسته‌بندی')),FilledButton(onPressed:add,child:const Text('افزودن منبع')),
  ])));
  @override void dispose(){title.dispose();url.dispose();category.dispose();super.dispose();}
}

class PortalPage extends StatefulWidget {
  final String kind;
  const PortalPage({super.key, required this.kind});

  @override
  State<PortalPage> createState() => _PortalPageState();
}

class _PortalPageState extends State<PortalPage> {
  bool refreshing = false;

  String get title => widget.kind == 'art'
      ? 'فرهنگ و هنر'
      : widget.kind == 'jobs'
          ? 'استخدام'
          : 'ویدئو و فناوری';

  List<(String, String, String, IconData)> get links {
    if (widget.kind == 'art') {
      return [
        ('ایران کارتون', 'مسابقه‌ها و آثار کارتونی', 'https://www.irancartoon.com/ir/contests', Icons.brush_rounded),
        ('روز‌رنگ', 'اخبار و آثار هنرهای تجسمی', 'https://roozrang.ir/category/news', Icons.palette_rounded),
        ('آرتی‌مگ', 'فرهنگ و هنر استان‌ها', 'https://artymag.ir/news/provinces', Icons.museum_rounded),
        ('فارس؛ ویترین', 'گزارش‌ها و محتوای منتخب', 'https://farsnews.ir/showcase', Icons.auto_awesome_rounded),
      ];
    }
    if (widget.kind == 'jobs') {
      return [
        ('ایران استخدام', 'آگهی‌ها، اخبار و آزمون‌های استخدامی', 'https://iranestekhdam.ir/', Icons.work_outline_rounded),
      ];
    }
    return [
      ('زومیت', 'فناوری، بررسی و ویدئو', 'https://www.zoomit.ir/', Icons.devices_rounded),
      ('زومجی', 'بازی، سینما و سرگرمی', 'https://www.zoomg.ir/', Icons.sports_esports_rounded),
      ('فارنِت', 'فناوری و آموزش', 'https://farnet.io/', Icons.tips_and_updates_rounded),
      ('زوم‌تک', 'گجت و فناوری', 'https://zoomtech.org/', Icons.phone_android_rounded),
      ('گجت‌نیوز', 'اخبار و ویدئوهای فناوری', 'https://gadgetnews.net/', Icons.smart_display_rounded),
      ('تد تاکس فارسی', 'ویدئوهای آموزشی و الهام‌بخش', 'https://tedtalks-fa.ir/', Icons.play_circle_outline_rounded),
    ];
  }

  bool _matches(dynamic article) {
    final category = (article.category as String).toLowerCase();
    final feed = (article.feedId as String).toLowerCase();
    if (widget.kind == 'art') {
      return category.contains('هنر') || feed.contains('roozrang') ||
          feed.contains('artymag') || feed.contains('irancartoon');
    }
    if (widget.kind == 'jobs') {
      return category.contains('استخدام') || feed.contains('iranestekhdam');
    }
    return category.contains('فناوری') || category.contains('آموزشی') ||
        feed.contains('zoom') || feed.contains('farnet') ||
        feed.contains('gadget') || feed.contains('ted');
  }

  Future<void> _refresh() async {
    if (refreshing) return;
    setState(() => refreshing = true);
    try {
      await newsService.refresh();
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListenableBuilder(
          listenable: newsService,
          builder: (context, _) {
            final articles = newsService.sorted(newsService.articles.where(_matches).toList());
            final relevantFeeds = newsService.feeds.where((feed) {
              final id = feed.id.toLowerCase();
              final category = feed.category.toLowerCase();
              if (widget.kind == 'art') {
                return category.contains('هنر') || id.contains('roozrang') || id.contains('artymag') || id.contains('farsshowcase');
              }
              if (widget.kind == 'jobs') return category.contains('استخدام') || id.contains('iranestekhdam');
              return category.contains('فناوری') || category.contains('آموزشی') ||
                  id.contains('zoom') || id.contains('farnet') || id.contains('gadget') || id.contains('ted');
            }).toList();
            final failedFeeds = relevantFeeds.where((feed) => newsService.feedErrors.containsKey(feed.id)).toList();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: Colors.lightBlueAccent, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'درگاه‌های منتخب $title و خبرهای دریافت‌شده از منابع فعال',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in links)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Icon(item.$4)),
                      title: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(item.$2),
                      trailing: const Icon(Icons.open_in_new_rounded),
                      onTap: () => launchUrl(
                        Uri.parse(item.$3),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF5FA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'وضعیت منابع: ${relevantFeeds.length - failedFeeds.length} از ${relevantFeeds.length} منبع بدون خطای دریافت در آخرین بررسی'
                    '${failedFeeds.isEmpty ? '' : ' • ناموفق: ${failedFeeds.map((f) => f.title).join('، ')}'}',
                    style: const TextStyle(color: Color(0xFF193653), fontSize: 11, height: 1.6),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text('آخرین مطالب دریافت‌شده', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                    ),
                    TextButton.icon(
                      onPressed: refreshing ? null : _refresh,
                      icon: refreshing
                          ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.refresh_rounded),
                      label: const Text('بروزرسانی'),
                    ),
                  ],
                ),
                if (articles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'هنوز مطلبی از این دسته دریافت نشده است. اتصال RSS بعضی سایت‌ها ممکن است تغییر کند؛ برای مشاهده مستقیم از درگاه‌های بالا استفاده کن.',
                      style: TextStyle(color: Colors.grey, height: 1.6),
                    ),
                  )
                else
                  for (final article in articles.take(30))
                    Card(
                      child: ListTile(
                        title: Text(article.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          '${article.feedTitle} • ${article.published.toLocal()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Icon(article.mediaUrl == null ? Icons.chevron_left_rounded : Icons.play_circle_fill_rounded),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ArticlePage(article)),
                        ),
                      ),
                    ),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'اگر منبع RSS پیوند مستقیم رسانه و مجوز پخش ارائه کند، دکمه پخش در صفحه مطلب آن را با پخش‌کننده دستگاه باز می‌کند؛ ویدئوهای تعبیه‌شده ناشران از طریق وب‌سایت اصلی باز می‌شوند.',
                    style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.6),
                  ),
                ),
              ],
            );
          },
        ),
      );
}
