import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../news/article_image.dart';
import '../news/news_models.dart';
import '../news/news_service.dart';
import 'sports_data_service.dart';

class TrendingMediaPanel extends StatefulWidget {
 final List<Article> articles; final ValueChanged<Article> onArticleTap;
 const TrendingMediaPanel({super.key,required this.articles,required this.onArticleTap});
 @override State<TrendingMediaPanel> createState()=>_TrendingMediaPanelState();
}
class _TrendingMediaPanelState extends State<TrendingMediaPanel> {
 final _sports=SportsDataService(); List<SportsMediaItem> _popular=[],_videos=[]; bool _loading=true;
 @override void initState(){super.initState();_load();}
 @override void dispose(){_sports.dispose();super.dispose();}
 Future<void> _load() async {
  try{final v=await Future.wait([_sports.loadMostReadNews(take:6),_sports.loadVideos(take:6)]);if(mounted)setState((){_popular=v[0];_videos=v[1];});}
  catch(_){/* RSS remains available when the external source is blocked. */}
  finally{if(mounted)setState((){_loading=false;});}
 }
 Future<void> _chooseInterest() async {
  final cats=widget.articles.map((a)=>a.category).toSet().toList()..sort();if(cats.isEmpty)return;
  final chosen=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:const Text('اولویت موضوعی هدر'),children:[for(final c in cats)SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,c),child:Text(c))]));
  if(chosen!=null)await newsService.setPreferredCategory(chosen);
 }
 Future<void> _openUrl(String url) async {final ok=await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication);if(!ok&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('بازکردن سایت مرجع ممکن نشد.')));}
 @override Widget build(BuildContext context) {
  final remoteCards=<Widget>[for(final x in _popular)_remoteCard(x),for(final x in _videos)_remoteCard(x)];
  final localCards=<Widget>[for(final a in widget.articles.take(8))_articleCard(a)];
  final preferred=newsService.preferredCategory;
  final sportsPreferred=preferred!=null&&RegExp(r'ورزشی|فوتبال|والیبال|بسکتبال|فوتسال').hasMatch(preferred);
  final cards=preferred==null||sportsPreferred?[...remoteCards,...localCards]:[...localCards,...remoteCards];
  return Container(padding:const EdgeInsets.fromLTRB(14,14,14,12),decoration:BoxDecoration(
   borderRadius:BorderRadius.circular(24),gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF173866),Color(0xFF0D3D70),Color(0xFF26315D)]),
   border:Border.all(color:const Color(0xFF2E78B2)),boxShadow:const [BoxShadow(color:Color(0x3327B9F2),blurRadius:22,offset:Offset(0,8))]),
   child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[const Icon(Icons.local_fire_department_rounded,color:Color(0xFFFFC46B)),const SizedBox(width:7),
     const Expanded(child:Text('ترند خبر و ویدئو از منابع مختلف',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14))),
     PopupMenuButton<String>(icon:const Icon(Icons.tune_rounded,color:Colors.white70),onSelected:(v)async{if(v=='choose')await _chooseInterest();if(v=='clear')await newsService.clearInterests();},
      itemBuilder:(_)=>const [PopupMenuItem(value:'choose',child:Text('انتخاب علاقه‌مندی هدر')),PopupMenuItem(value:'clear',child:Text('پاک‌کردن علاقه‌مندی‌ها'))]),
    ]),
    if(preferred!=null)Padding(padding:const EdgeInsets.only(top:2,bottom:7),child:Text('اولویت فعلی: $preferred',style:const TextStyle(color:Color(0xFFBDE8FF),fontSize:10))),
    if(_loading)const LinearProgressIndicator(minHeight:2),const SizedBox(height:9),
    SizedBox(height:164,child:cards.isEmpty?const Center(child:Text('برای نمایش ترندها، خبرها را به‌روزرسانی کنید.',style:TextStyle(color:Colors.white70))):
     ListView.separated(scrollDirection:Axis.horizontal,itemCount:cards.length,separatorBuilder:(_,__)=>const SizedBox(width:10),itemBuilder:(_,i)=>cards[i])),
    const SizedBox(height:7),const Text('آمار بازدید فقط برای مواردی نمایش داده می‌شود که خود منبع آن را ارائه کند؛ سایر خبرها بر اساس تازگی و علاقه‌مندی مرتب می‌شوند.',style:TextStyle(color:Color(0xFFB8D5F0),fontSize:10,height:1.4)),
   ]));
 }
 Widget _remoteCard(SportsMediaItem item)=>InkWell(onTap:()async{await newsService.recordCategoryInterest('ورزشی');await _openUrl(item.url);},borderRadius:BorderRadius.circular(17),child:Container(width:230,decoration:BoxDecoration(color:const Color(0xFF0C203A),borderRadius:BorderRadius.circular(17),border:Border.all(color:const Color(0xFF477DAE))),
  child:ClipRRect(borderRadius:BorderRadius.circular(17),child:Stack(fit:StackFit.expand,children:[
   if(item.imageUrl!=null)Image.network(item.imageUrl!,fit:BoxFit.cover,errorBuilder:(_,__,___)=>_fallback(item.type))else _fallback(item.type),
   const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x11000000),Color(0xEE061326)]))),
   if(item.type=='video')const Center(child:Icon(Icons.play_circle_fill_rounded,size:56,color:Colors.white)),
   Positioned(top:8,right:8,child:_tag(item.type=='video'?'ویدئو ورزش سه':'پربازدید ورزش سه')),
   Positioned(left:9,right:9,bottom:9,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(item.title,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:12,height:1.4)),
    if(item.views!=null)Text('بازدید: ${item.views}',style:const TextStyle(color:Color(0xFFBDE8FF),fontSize:10)),
   ])),
  ]))));
 Widget _articleCard(Article a)=>InkWell(onTap:()async{if(a.mediaUrl!=null){await newsService.recordCategoryInterest(a.category);await _openUrl(a.link);}else{widget.onArticleTap(a);}},borderRadius:BorderRadius.circular(17),child:Container(width:230,decoration:BoxDecoration(color:const Color(0xFF0C203A),borderRadius:BorderRadius.circular(17),border:Border.all(color:const Color(0xFF477DAE))),
  child:ClipRRect(borderRadius:BorderRadius.circular(17),child:Stack(fit:StackFit.expand,children:[
   ArticleImage(imageUrl:a.image,articleUrl:a.link),
   if(a.mediaUrl!=null)const Center(child:Icon(Icons.play_circle_fill_rounded,size:56,color:Colors.white)),
   const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x11000000),Color(0xEE061326)]))),
   Positioned(top:8,right:8,child:_tag('${a.feedTitle} • تازه')),
   Positioned(left:9,right:9,bottom:9,child:Text(a.title,maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:12,height:1.4))),
  ]))));
 Widget _tag(String s)=>Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),decoration:BoxDecoration(color:const Color(0xDD0D2944),borderRadius:BorderRadius.circular(10)),child:Text(s,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xFFBDE8FF),fontSize:9,fontWeight:FontWeight.bold)));
 Widget _fallback(String type)=>Container(color:const Color(0xFF17385B),child:Center(child:Icon(type=='video'?Icons.play_circle_outline:Icons.newspaper_rounded,color:const Color(0xFF8AB5D9),size:42)));
}
