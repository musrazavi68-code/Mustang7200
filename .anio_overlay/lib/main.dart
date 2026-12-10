import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme.dart';
import 'features/connect/proxy_service.dart';
import 'features/home/home_page.dart';
import 'features/extra/extra_hub.dart';
import 'features/news/news_service.dart';
import 'features/telegram/telegram_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await themeController.load();
  await newsService.load();
  await telegramService.load();
  await proxyService.load();
  runApp(const AnioApp());
}

class AnioApp extends StatelessWidget {
  const AnioApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: themeController,
    builder: (context, _) => MaterialApp(
      title: 'ANIO — All News in One',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: themeController.themeData,
      home: const AnioHomeShell(),
    ),
  );
}

class AnioHomeShell extends StatelessWidget {
  const AnioHomeShell({super.key});
  @override
  Widget build(BuildContext context) => Stack(children: [
    const HomePage(),
    Positioned(
      right: 14,
      bottom: 18,
      child: SafeArea(
        child: FloatingActionButton.extended(
          heroTag: 'anio-all-features',
          icon: const Icon(Icons.widgets_rounded),
          label: const Text('امکانات'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraHubPage())),
        ),
      ),
    ),
  ]);
}
