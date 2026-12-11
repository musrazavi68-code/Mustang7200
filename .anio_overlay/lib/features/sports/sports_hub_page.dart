import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'sports_data_service.dart';

class SportsHubPage extends StatefulWidget {
 const SportsHubPage({super.key});
 @override State<SportsHubPage> createState()=>_SportsHubPageState();
}
class _SportsHubPageState extends State<SportsHubPage> {
 final _service=SportsDataService();
 String _sport = 'football';
 List<SportsLeague> _leagues = [];
 SportsLeague? _selected;
 SportsStandings? _standings;
 bool _busy = false;
 String? _error;
 int _requestGeneration = 0;

 @override
 void initState() {
  super.initState();
  _loadSport(_sport);
 }

 @override
 void dispose() {
  _requestGeneration++;
  _service.dispose();
  super.dispose();
 }

 Future<void> _loadSport(String sport) async {
  final generation = ++_requestGeneration;
  setState(() {
   _sport = sport;
   _busy = true;
   _error = null;
   _standings = null;
   _selected = null;
   _leagues = [];
  });
  try {
   final leagues = await _service.loadLeagues(sport);
   if (!mounted || generation != _requestGeneration) return;
   if (leagues.isEmpty) {
    throw const SportsApiException('برای این رشته ورزشی لیگ فعالی از منبع دریافت نشد.');
   }
   var selected = leagues.first;
   if (sport == 'football') {
    for (final league in leagues) {
     if (league.id == 6) {
      selected = league;
      break;
     }
    }
   }
   setState(() {
    _leagues = leagues;
    _selected = selected;
   });
   await _loadLeague(selected, generation: generation);
  } catch (error) {
   if (mounted && generation == _requestGeneration) {
    setState(() => _error = error.toString());
   }
  } finally {
   if (mounted && generation == _requestGeneration) {
    setState(() => _busy = false);
   }
  }
 }

 Future<void> _loadLeague(
  SportsLeague league, {
  int? generation,
 }) async {
  final request = generation ?? ++_requestGeneration;
  if (!mounted || request != _requestGeneration) return;
  setState(() {
   _selected = league;
   _busy = true;
   _error = null;
   _standings = null;
  });
  try {
   final value = await _service.loadStandings(_sport, league);
   if (mounted && request == _requestGeneration) {
    setState(() => _standings = value);
   }
  } catch (error) {
   if (mounted && request == _requestGeneration) {
    setState(() => _error = error.toString());
   }
  } finally {
   if (mounted && request == _requestGeneration) {
    setState(() => _busy = false);
   }
  }
 }

 Future<void> _open(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null ||
      !uri.hasAuthority ||
      !{'http', 'https'}.contains(uri.scheme.toLowerCase())) {
   if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
     const SnackBar(content: Text('نشانی صفحه مرجع معتبر نیست.')),
    );
   }
   return;
  }
  final opened = await launchUrl(
   uri,
   mode: LaunchMode.externalApplication,
  );
  if (!opened && mounted) {
   ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('بازکردن صفحه مرجع ممکن نشد.')),
   );
  }
 }
 String? _flag(String? code){
  if(code==null||code.length!=2)return null;final c=code.toUpperCase();
  if(!RegExp(r'^[A-Z]{2}$').hasMatch(c))return null;
  return String.fromCharCodes(c.codeUnits.map((x)=>0x1F1E6+x-65));
 }
 Widget _team(SportsStandingRow row){
  final flag=_flag(row.countryCode);
  return Row(mainAxisSize:MainAxisSize.min,children:[
   if(row.logoUrl!=null)Padding(padding:const EdgeInsets.only(left:6),child:Image.network(row.logoUrl!,width:22,height:22,errorBuilder:(_,__,___)=>const SizedBox(width:22))),
   if(flag!=null)Padding(padding:const EdgeInsets.only(left:5),child:Text(flag)),
   ConstrainedBox(constraints:const BoxConstraints(maxWidth:170),child:Text(row.name,maxLines:1,overflow:TextOverflow.ellipsis)),
  ]);
 }
 Widget _table(SportsStandingGroup group) {
  final volleyball=_sport=='volleyball';
  final basketball=_sport=='basketball';
  final columns=<DataColumn>[
    const DataColumn(label:Text('رتبه')),
    const DataColumn(label:Text('تغییر')),
    const DataColumn(label:Text('باشگاه')),
    const DataColumn(label:Text('بازی')),
    const DataColumn(label:Text('برد')),
    if(!volleyball&&!basketball) const DataColumn(label:Text('مساوی')),
    const DataColumn(label:Text('باخت')),
    if(volleyball) const DataColumn(label:Text('ست برد')),
    if(volleyball) const DataColumn(label:Text('ست باخت')),
    if(basketball) const DataColumn(label:Text('امتیاز زده')),
    if(basketball) const DataColumn(label:Text('امتیاز خورده')),
    if(!volleyball&&!basketball) const DataColumn(label:Text('تفاضل گل')),
    const DataColumn(label:Text('امتیاز')),
    const DataColumn(label:Text('فرم')),
  ];
  final rows=<DataRow>[];
  for(final r in group.rows) {
    rows.add(DataRow(
      onSelectChanged:r.teamId==null?null:(_)=>_open('https://www.varzesh3.com/team/${r.teamId}'),
      cells:[
        DataCell(Text('${r.rank}')),
        DataCell(Text(r.rankChange==null?'—':r.rankChange!>0?'↑ ${r.rankChange}':r.rankChange!<0?'↓ ${r.rankChange!.abs()}':'—')),
        DataCell(_team(r)),
        DataCell(Text('${r.played??'—'}')),
        DataCell(Text('${r.won??'—'}')),
        if(!volleyball&&!basketball) DataCell(Text('${r.drawn??'—'}')),
        DataCell(Text('${r.lost??'—'}')),
        if(volleyball) DataCell(Text('${r.setsWon??'—'}')),
        if(volleyball) DataCell(Text('${r.setsLost??'—'}')),
        if(basketball) DataCell(Text('${r.totalPointsScored??'—'}')),
        if(basketball) DataCell(Text('${r.totalPointsConceded??'—'}')),
        if(!volleyball&&!basketball) DataCell(Text(r.goalDifference==null?'—':'${r.goalDifference}')),
        DataCell(Text('${r.points??'—'}',style:const TextStyle(fontWeight:FontWeight.w900))),
        DataCell(Text(r.form.isEmpty?'—':r.form,style:const TextStyle(letterSpacing:2,fontWeight:FontWeight.bold))),
      ],
    ));
  }
  return SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
    columnSpacing:16,horizontalMargin:10,dataRowMinHeight:46,dataRowMaxHeight:56,
    columns:columns,rows:rows,
  ));
 }
 @override Widget build(BuildContext context){
  final fallback=_standings?.pageUrl??(_selected==null?'https://www.varzesh3.com':'https://www.varzesh3.com/league/${_selected!.id}');
  return Scaffold(appBar:AppBar(title:const Text('جدول‌ها و رده‌بندی ورزشی'),actions:[IconButton(tooltip:'بازخوانی',onPressed:_selected==null?null:()=>_loadLeague(_selected!),icon:const Icon(Icons.refresh))]),
   body:ListView(padding:const EdgeInsets.all(14),children:[
    const Text('رشته ورزشی',style:TextStyle(fontWeight:FontWeight.w900)),const SizedBox(height:8),
    Wrap(spacing:7,runSpacing:7,children:[for(final e in SportsDataService.sports.entries)ChoiceChip(label:Text(e.value),selected:_sport==e.key,onSelected:(_)=>_loadSport(e.key))]),
    const SizedBox(height:14),
    DropdownButtonFormField<SportsLeague>(value:_selected,decoration:const InputDecoration(labelText:'انتخاب لیگ یا رقابت',border:OutlineInputBorder()),
     items:[for(final l in _leagues)DropdownMenuItem(value:l,child:Text(l.name,overflow:TextOverflow.ellipsis))],onChanged:_busy?null:(v)=>v==null?null:_loadLeague(v)),
    if(_busy)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator())),
    if(_error!=null)Container(margin:const EdgeInsets.only(top:14),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Theme.of(context).colorScheme.errorContainer,borderRadius:BorderRadius.circular(14)),child:Text(_error!)),
    if(_standings!=null)...[
     const SizedBox(height:14),
     Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(_standings!.leagueName,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w900)),const SizedBox(height:4),
      Text(_standings!.updatedAt==null?'زمان به‌روزرسانی از منبع اعلام نشده است.':'آخرین به‌روزرسانی منبع: ${_standings!.updatedAt}',style:Theme.of(context).textTheme.bodySmall),
      const SizedBox(height:6),const Text('منبع: داده عمومی وب‌سایت ورزش سه',style:TextStyle(fontSize:11)),
     ]))),
     for(final g in _standings!.groups)...[
      if(_standings!.groups.length>1)Padding(padding:const EdgeInsets.fromLTRB(4,12,4,4),child:Text(g.title,style:const TextStyle(fontWeight:FontWeight.w900))),
      Card(clipBehavior:Clip.antiAlias,child:_table(g)),
     ],
    ],
    if(_standings!=null)OutlinedButton.icon(onPressed:()=>_open(_standings!.pageUrl),icon:const Icon(Icons.open_in_new),label:const Text('مشاهده صفحه لیگ در ورزش سه')),
    if(_error!=null||_standings==null)...[
     const SizedBox(height:8),OutlinedButton.icon(onPressed:()=>_open(fallback),icon:const Icon(Icons.open_in_new),label:const Text('مشاهده جدول در سایت ورزش سه')),
     if(_sport=='football'&&_selected?.id==6)OutlinedButton.icon(onPressed:()=>_open('https://soot360.com/embed/league/6'),icon:const Icon(Icons.table_chart),label:const Text('جدول پشتیبان لیگ برتر ایران')),
    ],
    const SizedBox(height:16),const Text('رتبه، امتیاز و فرم فقط در صورت دریافت از منبع نمایش داده می‌شود. در صورت محدودیت دسترسی، صفحه مرجع را باز کنید.',style:TextStyle(fontSize:11,color:Colors.grey)),
   ]));
 }
}
