import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../news/article_page.dart';
import '../news/article_image.dart';
import '../../core/util.dart';
import '../news/news_models.dart';
import '../news/news_service.dart';
import '../sports/sports_hub_page.dart';
import '../telegram/telegram_page.dart';
import 'feed_url_validator.dart';
import 'feed_manager_logic.dart';
import 'portal_source_mapping.dart';
import 'ludo_rules.dart';
import 'weather_payload_validator.dart';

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
      ('کانال‌های تلگرام و بله', Icons.send_rounded, const TelegramPage()),
      ('اینستاگرام و استوری‌ها', Icons.camera_alt_rounded, const InstagramPage()),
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
  final provinces=<String,List<String>>{
    'تهران':['تهران','ری','شهریار','دماوند'],
    'خراسان رضوی':['مشهد','نیشابور','سبزوار','تربت حیدریه'],
    'اصفهان':['اصفهان','کاشان','خمینی‌شهر'],
    'فارس':['شیراز','مرودشت','کازرون'],
    'آذربایجان شرقی':['تبریز','مراغه','مرند'],
    'آذربایجان غربی':['ارومیه','خوی','مهاباد'],
    'گیلان':['رشت','انزلی','لاهیجان'],
    'مازندران':['ساری','بابل','آمل'],
    'خوزستان':['اهواز','آبادان','دزفول'],
    'کرمان':['کرمان','رفسنجان','جیرفت'],
    'یزد':['یزد','میبد'],
    'قم':['قم'],
    'هرمزگان':['بندرعباس','قشم','میناب'],
    'البرز':['کرج','هشتگرد'],
    'قزوین':['قزوین','تاکستان'],
    'زنجان':['زنجان','ابهر'],
    'همدان':['همدان','ملایر'],
    'کردستان':['سنندج','سقز'],
    'کرمانشاه':['کرمانشاه','اسلام‌آباد غرب'],
    'لرستان':['خرم‌آباد','بروجرد'],
    'مرکزی':['اراک','ساوه'],
    'اردبیل':['اردبیل','پارس‌آباد'],
    'بوشهر':['بوشهر','برازجان'],
    'چهارمحال و بختیاری':['شهرکرد'],
    'کهگیلویه و بویراحمد':['یاسوج'],
    'سیستان و بلوچستان':['زاهدان','چابهار'],
    'خراسان شمالی':['بجنورد'],
    'خراسان جنوبی':['بیرجند'],
    'سمنان':['سمنان','شاهرود'],
    'گلستان':['گرگان','گنبد کاووس'],
    'ایلام':['ایلام'],
  };
  String province='تهران';
  String city='تهران';
  Map<String,dynamic>? weather; bool busy=false; String? error;
  int _loadGeneration=0;
  Future<void> load() async {
    final generation=++_loadGeneration;
    final requestedCity=city;
    setState(() { busy=true; error=null; weather=null; });
    try {
      final g=await http.get(Uri.https('geocoding-api.open-meteo.com','/v1/search',{'name':requestedCity,'count':'1','language':'fa','format':'json','countryCode':'IR'})).timeout(const Duration(seconds:15));
      if(g.statusCode!=200) throw Exception('خطای سرویس مکان‌یابی (${g.statusCode})');
      final decoded=jsonDecode(g.body);
      final found=decoded is Map ? decoded['results'] : null;
      if(found is! List||found.isEmpty) throw Exception('شهر پیدا نشد');
      final p=found.first;
      if(p is! Map||p['latitude']==null||p['longitude']==null||p['country_code']!='IR') throw Exception('مختصات شهر در ایران معتبر نیست');
      final response=await http.get(Uri.https('api.open-meteo.com','/v1/forecast',{'latitude':'${p['latitude']}','longitude':'${p['longitude']}','current':'temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,wind_speed_10m','hourly':'temperature_2m,precipitation_probability','daily':'temperature_2m_max,temperature_2m_min,precipitation_probability_max','timezone':'auto','forecast_days':'7'})).timeout(const Duration(seconds:20));
      if(response.statusCode!=200) throw Exception('خطای سرویس پیش‌بینی (${response.statusCode})');
      final payload=jsonDecode(response.body);
      if(!isValidOpenMeteoPayload(payload)) throw Exception('ساختار پاسخ آب‌وهوا ناقص یا نامعتبر است');
      if(!mounted||generation!=_loadGeneration) return;
      weather=Map<String,dynamic>.from(payload);
    } catch(e) {
      if(mounted&&generation==_loadGeneration) error='دریافت اطلاعات ناموفق بود: $e';
    } finally {
      if(mounted&&generation==_loadGeneration) setState(()=>busy=false);
    }
  }
  @override void initState(){super.initState();load();}
  @override Widget build(BuildContext context) {
    final c=weather?['current'] as Map<String,dynamic>?;
    final h=weather?['hourly'] as Map<String,dynamic>?;
    final d=weather?['daily'] as Map<String,dynamic>?;
    return Scaffold(appBar:AppBar(title:const Text('آب‌وهوای شهرها')),body:ListView(padding:const EdgeInsets.all(16),children:[
      DropdownButtonFormField<String>(value:province,decoration:const InputDecoration(labelText:'استان',border:OutlineInputBorder()),items:[for(final x in provinces.keys)DropdownMenuItem(value:x,child:Text(x))],onChanged:(v){if(v!=null){setState(() { province=v; city=provinces[v]!.first; });load();}}),
      const SizedBox(height:10),
      DropdownButtonFormField<String>(value:city,decoration:const InputDecoration(labelText:'شهر',border:OutlineInputBorder()),items:[for(final x in provinces[province]!)DropdownMenuItem(value:x,child:Text(x))],onChanged:(v){if(v!=null){setState(()=>city=v);load();}}),
      if(busy) const Center(child:CircularProgressIndicator()),
      if(error!=null) Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(error!,style:const TextStyle(color:Colors.red)),
        TextButton.icon(onPressed:busy?null:load,icon:const Icon(Icons.refresh_rounded),label:const Text('تلاش دوباره')),
      ]),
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

class LudoPage extends StatelessWidget {
  const LudoPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('منچ دو نفره')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(
      mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.casino_rounded, size: 76, color: Color(0xFFFFD479)),
        const SizedBox(height: 16),
        const Text('حریف خودت را انتخاب کن', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('چهار مهره برای هر بازیکن، خروج با عدد ۶، خانه امن، زدن مهره حریف و رسیدن به خانه پایانی.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, height: 1.7)),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          icon: const Icon(Icons.smart_toy_rounded), label: const Text('بازی با روبات'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LudoMatchPage(vsRobot: true))),
        )),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          icon: const Icon(Icons.people_alt_rounded), label: const Text('بازی با انسان'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LudoMatchPage(vsRobot: false))),
        )),
      ],
    )),
  );
}

class LudoMatchPage extends StatefulWidget {
  final bool vsRobot;
  const LudoMatchPage({super.key, required this.vsRobot});
  @override
  State<LudoMatchPage> createState() => _LudoMatchPageState();
}

class _LudoMatchPageState extends State<LudoMatchPage> {
  static const int finish = 57;
  static const List<int> safeSquares = [0, 8, 13, 21, 26, 34, 39, 47];
  static const List<Color> colors = [Color(0xFFE84A5F), Color(0xFF35B7E8)];
  static const List<List<int>> track = [
    [0,0],[1,0],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[8,0],[9,0],[10,0],[11,0],[12,0],[13,0],
    [13,1],[13,2],[13,3],[13,4],[13,5],[13,6],[13,7],[13,8],[13,9],[13,10],[13,11],[13,12],[13,13],
    [12,13],[11,13],[10,13],[9,13],[8,13],[7,13],[6,13],[5,13],[4,13],[3,13],[2,13],[1,13],[0,13],
    [0,12],[0,11],[0,10],[0,9],[0,8],[0,7],[0,6],[0,5],[0,4],[0,3],[0,2],[0,1],
  ];
  static const List<List<List<int>>> homes = [
    [[2,2],[4,2],[2,4],[4,4]],
    [[9,9],[11,9],[9,11],[11,11]],
  ];
  static const List<List<List<int>>> lanes = [
    [[1,1],[2,2],[3,3],[4,4],[5,5],[6,6]],
    [[12,12],[11,11],[10,10],[9,9],[8,8],[7,7]],
  ];
  final rng = Random();
  List<int> red = [-1,-1,-1,-1];
  List<int> blue = [-1,-1,-1,-1];
  int turn = 0, dice = 1;
  int boardSkin = 0;
  bool rolled = false, busy = false, won = false;
  String? status;

  static const List<String> skinNames = ['سنگی', 'چوبی', 'شیشه‌ای', 'فلزی'];
  static const List<Color> skinBases = [
    Color(0xFF0B1E33), Color(0xFF382719), Color(0xFF173B52), Color(0xFF252D38),
  ];
  static const List<Color> skinTracks = [
    Color(0xFF315474), Color(0xFF80552F), Color(0xFF4B8298), Color(0xFF65717E),
  ];

  List<int> get active => turn == 0 ? red : blue;
  List<int> get opponent => turn == 0 ? blue : red;
  int get startOffset => turn == 0 ? 0 : 26;
  List<int> legal(int roll, List<int> pawns) => legalLudoPawnIndices(pawns, roll, finish: finish);

  Future<void> rollDice() async {
    if (busy || rolled || won || (widget.vsRobot && turn == 1)) return;
    setState(() { busy = true; dice = rng.nextInt(6)+1; rolled = true; });
    await HapticFeedback.mediumImpact();
    final moves = legal(dice, active);
    if (moves.isEmpty) {
      setState(() { status = 'حرکت مجاز نیست؛ نوبت بعدی.'; rolled = false; turn = nextLudoTurnAfterNoMove(turn, dice); busy = false; });
      if (mounted && widget.vsRobot && turn == 1) await robotTurn();
    } else if (moves.length == 1) {
      await movePawn(moves.first);
    } else {
      setState(() { status = 'یکی از مهره‌های روشن را انتخاب کن.'; busy = false; });
    }
  }

  Future<void> robotTurn() async {
    // Keep consecutive extra rolls iterative: an unusual streak of sixes must
    // never grow the asynchronous call stack.
    while (mounted && !won && turn == 1) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted || won || turn != 1) return;
      setState(() { busy = true; dice = rng.nextInt(6)+1; rolled = true; });
      final moves = legal(dice, blue);
      if (moves.isEmpty) {
        final extraRoll = dice == 6;
        setState(() {
          status = 'روبات حرکت مجاز ندارد.';
          rolled = false;
          turn = nextLudoTurnAfterNoMove(turn, dice);
          busy = false;
        });
        if (!extraRoll) return;
        continue;
      }
      var choice = moves.first, best = -99999;
      final redProgress = red.fold<int>(0, (sum, p) => sum + (p < 0 ? 0 : p));
      final blueProgress = blue.fold<int>(0, (sum, p) => sum + (p < 0 ? 0 : p));
      final isBehind = blueProgress + 10 < redProgress;
      for (final i in moves) {
        final next = blue[i] == -1 ? 0 : blue[i] + dice;
        final global = (26 + next) % 52;
        final safe = safeSquares.contains(global) || next >= 52;
        final capture = !safe && red.any((p) => p >= 0 && p < 52 && p % 52 == global);
        final exposed = !safe && red.any((p) => p >= 0 && p < 52 && ((p - global + 52) % 52) <= 6);
        // Adaptive policy: when behind, prioritize tactical captures; when ahead,
        // favor safe progress and avoid squares the opponent can threaten soon.
        final score = (capture ? (isBehind ? 220 : 150) : 0) +
            (safe ? 28 : 0) + next * (isBehind ? 2 : 3) -
            (exposed && !capture ? (isBehind ? 12 : 55) : 0);
        if (score > best) { best = score; choice = i; }
      }
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      await movePawn(choice, continueRobot: false);
    }
  }

  Future<void> movePawn(int index, {bool continueRobot = true}) async {
    if (!rolled || index < 0 || index > 3) return;
    final pawns = active;
    final old = pawns[index];
    if ((old == -1 && dice != 6) || (old >= 0 && old + dice > finish)) return;
    final next = old == -1 ? 0 : old + dice;
    setState(() {
      pawns[index] = next;
      if (next < 52) {
        final landing = (startOffset + next) % 52;
        final captured = ludoCaptureTargets(
          opponentProgress: opponent,
          landingSquare: landing,
          opponentStartOffset: turn == 0 ? 26 : 0,
          safeSquares: safeSquares.toSet(),
        );
        for (final capturedIndex in captured) {
          opponent[capturedIndex] = -1;
        }
      }
      rolled = false;
      won = pawns.every((p) => p == finish);
      status = next == finish ? 'مهره به خانه پایانی رسید!' : 'حرکت انجام شد.';
      if (!won && dice != 6) turn = 1-turn;
      busy = false;
    });
    await HapticFeedback.heavyImpact();
    if (continueRobot && mounted && !won && widget.vsRobot && turn == 1) await robotTurn();
  }

  void reset() => setState(() {
    red=[-1,-1,-1,-1]; blue=[-1,-1,-1,-1];
    turn=0; dice=1; rolled=false; busy=false; won=false; status=null;
  });

  Widget token(Color color, int n, {bool enabled=false, VoidCallback? onTap}) => GestureDetector(
    onTap: enabled ? onTap : null,
    child: Container(
      margin: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft,end: Alignment.bottomRight,colors:[color.withOpacity(.72),color]),
        border: Border.all(color: enabled ? Colors.amber : Colors.white, width: enabled ? 2.5 : 1),
        boxShadow: const [BoxShadow(color: Colors.black38,blurRadius: 3,offset: Offset(1,2))],
      ),
      child: Center(child: Text('${n+1}',style: const TextStyle(color:Colors.white,fontSize:9,fontWeight:FontWeight.w900))),
    ),
  );

  Widget board() => AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(context,box){
    final size=box.maxWidth, cell=size/14;
    final Set<int> valid=rolled && !(widget.vsRobot && turn==1) ? legal(dice,active).toSet() : <int>{};
    final cells=<Widget>[];
    for(var y=0;y<14;y++) for(var x=0;x<14;x++) {
      final trackIndex=track.indexWhere((p)=>p[0]==x&&p[1]==y);
      final homeRed=homes[0].indexWhere((p)=>p[0]==x&&p[1]==y);
      final homeBlue=homes[1].indexWhere((p)=>p[0]==x&&p[1]==y);
      Color? fill;
      if(trackIndex>=0) fill=skinTracks[boardSkin];
      if(homeRed>=0) fill=Colors.red.withOpacity(.22);
      if(homeBlue>=0) fill=Colors.lightBlue.withOpacity(boardSkin == 2 ? .34 : .22);
      final occupants=<Widget>[];
      for(var player=0;player<2;player++) {
        final ps=player==0?red:blue;
        for(var i=0;i<4;i++) {
          final progress=ps[i];
          var px=-1,py=-1;
          if(progress==-1){px=homes[player][i][0];py=homes[player][i][1];}
          else if(progress<52){final p=track[((player==0?0:26)+progress)%52];px=p[0];py=p[1];}
          else {final p=lanes[player][progress-52];px=p[0];py=p[1];}
          if(px==x&&py==y) {
            final canTap=player==turn && valid.contains(i);
            occupants.add(token(colors[player],i,enabled:canTap,onTap:()=>movePawn(i)));
          }
        }
      }
      cells.add(Positioned(left:x*cell,top:y*cell,width:cell,height:cell,child:Container(
        margin:const EdgeInsets.all(1),
        decoration:BoxDecoration(color:fill??skinBases[boardSkin],borderRadius:BorderRadius.circular(4),border:Border.all(color:boardSkin == 2 ? Colors.white24 : Colors.white10)),
        child:occupants.isEmpty?(trackIndex>=0?Center(child:Text('${trackIndex+1}',style:const TextStyle(color:Colors.white24,fontSize:7))):null)
          :Stack(children:[for(var i=0;i<occupants.length;i++)Positioned.fill(child:Padding(padding:EdgeInsets.all(i*1.5),child:occupants[i]))]),
      )));
    }
    return Container(decoration:BoxDecoration(color:skinBases[boardSkin],borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF76CFFF),width:2),boxShadow:boardSkin == 2 ? const [BoxShadow(color:Colors.lightBlueAccent,blurRadius:12)] : null),child:Stack(children:cells));
  }));

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.vsRobot?'منچ با روبات':'منچ دو نفره'),actions:[IconButton(onPressed:reset,icon:const Icon(Icons.refresh_rounded))]),
    body:ListView(padding:const EdgeInsets.all(14),children:[
      Row(children:[
        Expanded(child:Text('🔴 شما  ${red.where((p)=>p==57).length}/4',style:const TextStyle(fontWeight:FontWeight.w900))),
        Expanded(child:Text('🔵 ${widget.vsRobot?'روبات':'بازیکن دوم'}  ${blue.where((p)=>p==57).length}/4',textAlign:TextAlign.end,style:const TextStyle(fontWeight:FontWeight.w900))),
      ]),
      const SizedBox(height:10),
      Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[
        for(var i=0;i<skinNames.length;i++) ChoiceChip(
          label:Text(skinNames[i]), selected:boardSkin==i,
          onSelected:(_)=>setState(()=>boardSkin=i),
        ),
      ]),
      const SizedBox(height:10),board(),const SizedBox(height:14),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(18)),child:Column(children:[
        Text(won?(turn==0?'قرمز برنده شد!':'آبی برنده شد!'):'نوبت ${turn==0?'قرمز':'آبی'}',style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900)),
        Text('🎲 $dice',style:const TextStyle(color:Color(0xFFFFD479),fontSize:38)),
        if(status!=null)Text(status!,style:const TextStyle(color:Colors.white70,fontSize:12)),
        FilledButton(onPressed:busy||won||rolled||(widget.vsRobot&&turn==1)?null:rollDice,child:Text(busy?'در حال حرکت...':'پرتاب تاس')),
        if(rolled)const Text('مهره روشن را انتخاب کن؛ برای خروج از خانه عدد ۶ لازم است.',style:TextStyle(color:Colors.white70,fontSize:11)),
      ])),
      const Padding(padding:EdgeInsets.only(top:8),child:Text('قواعد: چهار مهره برای هر بازیکن، خروج با ۶، خانه امن، زدن مهره حریف و رسیدن دقیق به خانه پایانی. روبات با توجه به فاصله امتیازی و خطر مهره‌ها، تاکتیک خود را تغییر می‌دهد. پوسته صفحه را از سنگی، چوبی، شیشه‌ای و فلزی انتخاب کن.',style:TextStyle(color:Colors.grey,fontSize:11,height:1.6))),
    ]),
  );
}

class PianoPage extends StatefulWidget { const PianoPage({super.key}); @override State<PianoPage> createState()=>_PianoPageState(); }
class _PianoPageState extends State<PianoPage> {
  final player=AudioPlayer();
  final whiteHz=<double>[261.63,293.66,329.63,349.23,392.00,440.00,493.88,523.25,587.33,659.25,698.46,783.99,880.00,987.77,1046.50];
  final whiteNames=<String>['دو','رِ','می','فا','سُل','لا','سی','دو','رِ','می','فا','سُل','لا','سی','دو'];
  final blackAfter=<int>[0,1,3,4,5,7,8,10,11,12];
  final blackHz=<double>[277.18,311.13,369.99,415.30,466.16,554.37,622.25,739.99,830.61,932.33];
  int theme=0;
  int _playGeneration=0;
  String label='یک کلاویه را لمس کن';
  final palettes=<List<Color>>[
    [const Color(0xFFFFD88A),Colors.white,const Color(0xFF182D4A)],
    [const Color(0xFFB8E7FF),const Color(0xFFF5FBFF),const Color(0xFF163C5B)],
    [const Color(0xFFF6B7D2),const Color(0xFFFFF2F7),const Color(0xFF6B3150)],
  ];
  Uint8List wav(double f) {
    const rate=22050, samples=11025;
    final data=ByteData(44+samples*2);
    void u16(int o,int v)=>data.setUint16(o,v,Endian.little);
    void u32(int o,int v)=>data.setUint32(o,v,Endian.little);
    for(var i=0;i<4;i++){data.setUint8(i,'RIFF'.codeUnitAt(i));data.setUint8(8+i,'WAVE'.codeUnitAt(i));data.setUint8(12+i,'fmt '.codeUnitAt(i));data.setUint8(36+i,'data'.codeUnitAt(i));}
    u32(4,36+samples*2);u32(16,16);u16(20,1);u16(22,1);u32(24,rate);u32(28,rate*2);u16(32,2);u16(34,16);u32(40,samples*2);
    for(var i=0;i<samples;i++){final t=i/rate;final envelope=min(1.0,min(t/.015,(.5-t)/.10));final tone=sin(2*pi*f*t)+.22*sin(4*pi*f*t);data.setInt16(44+i*2,(tone*envelope*.28*32767).round(),Endian.little);}
    return data.buffer.asUint8List();
  }
  Future<void> play(double hz,String note) async {
    final generation=++_playGeneration;
    if(!mounted) return;
    setState(()=>label='نت $note');
    try {
      await HapticFeedback.mediumImpact();
      if(!mounted||generation!=_playGeneration) return;
      await player.stop();
      if(!mounted||generation!=_playGeneration) return;
      await player.play(BytesSource(wav(hz)));
    } catch(error) {
      if(mounted&&generation==_playGeneration) {
        setState(()=>label='پخش صدا ناموفق بود');
      }
    }
  }
  @override void dispose(){
    _playGeneration++;
    player.dispose();
    super.dispose();
  }
  @override Widget build(BuildContext context) {
    final palette=palettes[theme];
    return Scaffold(appBar:AppBar(title:const Text('پیانوی مجازی')),body:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
      Text(label,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w900)),
      const SizedBox(height:10),
      Wrap(spacing:8,children:[for(var i=0;i<palettes.length;i++)ChoiceChip(label:Text(['کلاسیک','یخی','فانتزی'][i]),selected:theme==i,onSelected:(_)=>setState(()=>theme=i))]),
      const SizedBox(height:12),
      Expanded(child:LayoutBuilder(builder:(context,box){
        final keyWidth=box.maxWidth/whiteHz.length, blackWidth=keyWidth*.62;
        return Stack(clipBehavior:Clip.none,children:[
          Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            for(var i=0;i<whiteHz.length;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:1),child:Material(
              color:palette[1],elevation:5,borderRadius:BorderRadius.circular(7),
              child:InkWell(onTap:()=>play(whiteHz[i],whiteNames[i]),child:Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.only(bottom:12),child:Text(whiteNames[i],style:TextStyle(color:palette[2],fontSize:10,fontWeight:FontWeight.bold))))),
            ))),
          ]),
          for(var i=0;i<blackAfter.length;i++)Positioned(left:(blackAfter[i]+1)*keyWidth-blackWidth/2,top:0,width:blackWidth,height:box.maxHeight*.61,
            child:Material(color:palette[2],elevation:9,borderRadius:const BorderRadius.vertical(bottom:Radius.circular(7)),
              child:InkWell(onTap:()=>play(blackHz[i],'دیز'),child:const Align(alignment:Alignment.bottomCenter,child:Padding(padding:EdgeInsets.only(bottom:8),child:Icon(Icons.circle,size:5,color:Colors.white54)))))),
        ]);
      })),
      const SizedBox(height:12),
      Text('دو اکتاو • صدای نت‌ها روی دستگاه تولید می‌شود • بازخورد لرزشی هنگام لمس',textAlign:TextAlign.center,style:TextStyle(color:palette[2],fontSize:11)),
    ])));
  }
}

class FeedManagerPage extends StatefulWidget {
  const FeedManagerPage({super.key});
  @override
  State<FeedManagerPage> createState() => _FeedManagerPageState();
}

class _FeedManagerPageState extends State<FeedManagerPage> {
  final title = TextEditingController();
  final url = TextEditingController();
  final category = TextEditingController(text: 'عمومی');
  final bulkText = TextEditingController();
  final Set<String> pinned = <String>{};
  final Set<String> selected = <String>{};
  bool bulkMode = false;
  bool importing = false;

  @override
  void initState() {
    super.initState();
    _loadPinned();
  }

  Future<void> _loadPinned() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => pinned.addAll(prefs.getStringList('anio.pinnedFeeds.v1') ?? const <String>[]));
  }

  Future<void> _savePinned() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('anio.pinnedFeeds.v1', pinned.toList()..sort());
  }

  Future<void> _togglePinned(Feed feed) async {
    setState(() {
      if (!pinned.add(feed.id)) pinned.remove(feed.id);
    });
    await _savePinned();
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> add() async {
    final parsed = parseFeedUri(url.text);
    final cleanTitle = title.text.trim();
    if (cleanTitle.isEmpty || parsed == null) {
      _message('نام و نشانی HTTPS معتبر بدون اطلاعات ورود وارد کن.');
      return;
    }
    if (newsService.feeds.any((feed) => feed.url == parsed.toString())) {
      _message('این منبع قبلاً اضافه شده است.');
      return;
    }
    await newsService.addFeed(Feed('custom_${DateTime.now().millisecondsSinceEpoch}', cleanTitle, parsed.toString(), category.text.trim().isEmpty ? 'عمومی' : category.text.trim()));
    title.clear();
    url.clear();
    _message('منبع اضافه شد. برای بررسی، بروزرسانی را اجرا کن.');
  }

  Future<void> importBulk() async {
    if (importing) return;
    final rows = parseFeedImportText(bulkText.text, newsService.feeds.map((feed) => feed.url));
    final valid = rows.where((row) => row.error == null).toList();
    final invalid = rows.length - valid.length;
    if (valid.isEmpty) {
      _message(rows.isEmpty ? 'خطی برای ورود وارد نشده است.' : 'هیچ ردیف معتبری برای ورود وجود ندارد.');
      return;
    }
    setState(() => importing = true);
    var added = 0;
    try {
      for (final row in valid) {
        await newsService.addFeed(Feed('bulk_${DateTime.now().microsecondsSinceEpoch}_${row.lineNumber}', row.title, row.url.toString(), row.category));
        added++;
      }
      bulkText.clear();
      _message('$added منبع اضافه شد؛ $invalid ردیف نامعتبر یا تکراری نادیده گرفته شد.');
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  Future<void> _edit(Feed feed) async {
    final t = TextEditingController(text: feed.title);
    final u = TextEditingController(text: feed.url);
    final cat = TextEditingController(text: feed.category);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ویرایش منبع'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, decoration: const InputDecoration(labelText: 'نام')),
          TextField(controller: u, decoration: const InputDecoration(labelText: 'نشانی RSS/Atom')),
          TextField(controller: cat, decoration: const InputDecoration(labelText: 'دسته‌بندی')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
        ],
      ),
    );
    if (ok == true) {
      final parsed = parseFeedUri(u.text);
      final cleanTitle = t.text.trim();
      if (cleanTitle.isEmpty || parsed == null) {
        _message('نام و نشانی HTTPS معتبر بدون اطلاعات ورود لازم است.');
      } else if (newsService.feeds.any((item) => item.id != feed.id && item.url == parsed.toString())) {
        _message('این نشانی قبلاً برای منبع دیگری ثبت شده است.');
      } else {
        final index = newsService.feeds.indexOf(feed);
        if (index >= 0) {
          newsService.feeds[index] = Feed(feed.id, cleanTitle, parsed.toString(), cat.text.trim().isEmpty ? 'عمومی' : cat.text.trim());
          await newsService.save();
          if (mounted) setState(() {});
        }
      }
    }
    t.dispose();
    u.dispose();
    cat.dispose();
  }

  Future<void> _removeOne(Feed feed) async {
    await newsService.removeFeed(feed);
    if (!mounted) return;
    setState(() => pinned.remove(feed.id));
    await _savePinned();
  }

  Future<void> _bulkEditCategory() async {
    if (selected.isEmpty) {
      _message('ابتدا منبع‌هایی را انتخاب کن.');
      return;
    }
    final controller = TextEditingController(text: 'عمومی');
    final categoryValue = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ویرایش گروهی دسته‌بندی'),
        content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'دسته‌بندی جدید')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('اعمال')),
        ],
      ),
    );
    controller.dispose();
    if (categoryValue == null) return;
    if (categoryValue.isEmpty) {
      _message('دسته‌بندی نمی‌تواند خالی باشد.');
      return;
    }
    for (var index = 0; index < newsService.feeds.length; index++) {
      final feed = newsService.feeds[index];
      if (selected.contains(feed.id)) {
        newsService.feeds[index] = Feed(feed.id, feed.title, feed.url, categoryValue);
      }
    }
    await newsService.save();
    if (!mounted) return;
    setState(() {
      selected.clear();
      bulkMode = false;
    });
    _message('دسته‌بندی منابع انتخاب‌شده به‌روزرسانی شد.');
  }

  Future<void> _removeSelected() async {
    final ids = Set<String>.of(selected);
    if (ids.isEmpty) {
      _message('ابتدا منبع‌هایی را انتخاب کن.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف گروهی منابع'),
        content: Text('آیا ${ids.length} منبع انتخاب‌شده حذف شوند؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final feed in List.of(newsService.feeds)) {
      if (ids.contains(feed.id)) await newsService.removeFeed(feed);
    }
    setState(() {
      selected.clear();
      bulkMode = false;
      pinned.removeAll(ids);
    });
    await _savePinned();
    _message('منابع انتخاب‌شده حذف شدند.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('مدیریت منابع خبری'),
      actions: [
        IconButton(
          tooltip: bulkMode ? 'پایان انتخاب گروهی' : 'انتخاب گروهی',
          icon: Icon(bulkMode ? Icons.close_rounded : Icons.checklist_rounded),
          onPressed: () => setState(() { bulkMode = !bulkMode; selected.clear(); }),
        ),
        if (bulkMode) ...[
          IconButton(
            tooltip: 'ویرایش دسته‌بندی انتخاب‌شده‌ها',
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: _bulkEditCategory,
          ),
          IconButton(
            tooltip: 'حذف انتخاب‌شده‌ها',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _removeSelected,
          ),
        ],
      ],
    ),
    body: ListenableBuilder(
      listenable: newsService,
      builder: (context, _) {
        final feeds = List.of(newsService.feeds)
          ..sort((a, b) {
            final pinOrder = (pinned.contains(b.id) ? 1 : 0).compareTo(pinned.contains(a.id) ? 1 : 0);
            return pinOrder != 0 ? pinOrder : a.title.toLowerCase().compareTo(b.title.toLowerCase());
          });
        return ListView(padding: const EdgeInsets.all(14), children: [
          Text('منابع فعال: ${feeds.length} • سنجاق‌شده: ${pinned.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
          if (bulkMode) Row(children: [
            TextButton(onPressed: () => setState(() => selected.addAll(feeds.map((feed) => feed.id))), child: const Text('انتخاب همه')),
            TextButton(onPressed: () => setState(selected.clear), child: const Text('لغو انتخاب')),
            const Spacer(),
            Text('${selected.length} انتخاب'),
          ]),
          for (final feed in feeds)
            Card(child: ListTile(
              leading: bulkMode
                ? Checkbox(value: selected.contains(feed.id), onChanged: (value) => setState(() { if (value == true) { selected.add(feed.id); } else { selected.remove(feed.id); } }))
                : Icon(newsService.feedErrors.containsKey(feed.id) ? Icons.error_outline_rounded : newsService.successfulFeeds.contains(feed.id) ? Icons.check_circle_outline_rounded : Icons.rss_feed_rounded,
                    color: newsService.feedErrors.containsKey(feed.id) ? Colors.orange : newsService.successfulFeeds.contains(feed.id) ? Colors.green : null),
              title: Text(feed.title),
              subtitle: Text('${feed.category} • ${newsService.articles.where((article) => article.feedId == feed.id).length} خبر • ${newsService.feedErrors[feed.id] ?? (newsService.successfulFeeds.contains(feed.id) ? 'دریافت موفق' : 'هنوز بررسی نشده')}\n${feed.url}', maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: bulkMode ? null : Wrap(children: [
                IconButton(tooltip: pinned.contains(feed.id) ? 'برداشتن سنجاق' : 'سنجاق منبع', icon: Icon(pinned.contains(feed.id) ? Icons.push_pin : Icons.push_pin_outlined, color: pinned.contains(feed.id) ? Colors.amber : null), onPressed: () => _togglePinned(feed)),
                IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(feed)),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _removeOne(feed)),
              ]),
            )),
          const Divider(),
          Text('افزودن یک منبع', style: Theme.of(context).textTheme.titleMedium),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'نام منبع')),
          TextField(controller: url, decoration: const InputDecoration(labelText: 'آدرس RSS/Atom'), keyboardType: TextInputType.url),
          TextField(controller: category, decoration: const InputDecoration(labelText: 'دسته‌بندی')),
          FilledButton(onPressed: add, child: const Text('افزودن منبع')),
          const Divider(),
          Text('افزودن گروهی منابع', style: Theme.of(context).textTheme.titleMedium),
          const Text('هر خط با این قالب: نام منبع | https://example.com/feed.xml | دسته‌بندی', style: TextStyle(fontSize: 12, color: Colors.grey)),
          TextField(controller: bulkText, minLines: 3, maxLines: 7, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'خبرگزاری نمونه | https://example.com/rss | فناوری')),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: importing ? null : importBulk, icon: importing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.playlist_add_rounded), label: const Text('اعتبارسنجی و افزودن گروهی')),
        ]);
      },
    ),
  );

  @override
  void dispose() {
    title.dispose();
    url.dispose();
    category.dispose();
    bulkText.dispose();
    super.dispose();
  }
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
        ('آگهی‌های استخدامی', 'جست‌وجوی فرصت‌های شغلی و موقعیت‌های استخدام', 'https://kar.iranestekhdam.ir/redirect-to?link=job', Icons.work_outline_rounded),
        ('اخبار مهم استخدام', 'اطلاعیه‌ها و خبرهای استخدامی ایران', 'https://iranestekhdam.ir/', Icons.campaign_outlined),
        ('آزمون‌های استخدامی', 'جست‌وجوی اطلاعیه‌ها و آزمون‌های استخدامی', 'https://iranestekhdam.ir/?s=%D8%A2%D8%B2%D9%85%D9%88%D9%86+%D8%A7%D8%B3%D8%AA%D8%AE%D8%AF%D8%A7%D9%85%DB%8C', Icons.assignment_turned_in_outlined),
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

  bool _matches(dynamic article) => matchesAnioPortal(
    kind: widget.kind,
    category: article.category.toString(),
    sourceId: article.feedId.toString(),
  );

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
            final relevantFeeds = newsService.feeds.where((feed) => matchesAnioPortal(
              kind: widget.kind,
              category: feed.category,
              sourceId: feed.id,
            )).toList();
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
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArticlePage(article))),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 104,
                                height: 92,
                                child: ArticleImage(imageUrl: article.image as String?, articleUrl: article.link as String),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(article.title, textDirection: TextDirection.rtl, maxLines: 2, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                                const SizedBox(height: 5),
                                Text(stripHtml(article.content), textDirection: TextDirection.rtl, maxLines: 3, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: Colors.grey, height: 1.45)),
                                const SizedBox(height: 5),
                                Row(children: [
                                  Expanded(child: Text('${article.feedTitle} • ${article.published.toLocal()}',
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.grey))),
                                  Icon(article.mediaUrl == null ? Icons.chevron_left_rounded : Icons.play_circle_fill_rounded, size: 20),
                                ]),
                              ],
                            )),
                          ]),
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
