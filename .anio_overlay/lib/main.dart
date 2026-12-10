import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme.dart';
import 'core/responsive.dart';
import 'features/connect/proxy_service.dart';
import 'features/home/anio_dashboard.dart';
import 'features/extra/extra_hub.dart';
import 'features/news/news_service.dart';
import 'features/news/news_page.dart';
import 'features/games/game_center_page.dart';
import 'features/ai/ai_summary_page.dart';
import 'features/telegram/telegram_service.dart';

Future<void> _initializeService(
  String name,
  Future<void> Function() initialize,
) async {
  try {
    await initialize();
  } catch (error, stackTrace) {
    // A failed optional cache/service must not prevent the dashboard from opening.
    debugPrint('ANIO startup: ' + name + ' initialization failed: ' + error.toString());
    debugPrintStack(stackTrace: stackTrace);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeService('theme', themeController.load);
  await _initializeService('news', newsService.load);
  await _initializeService('telegram', telegramService.load);
  await _initializeService('proxy', proxyService.load);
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

class AnioHomeShell extends StatefulWidget {
  const AnioHomeShell({super.key});

  @override
  State<AnioHomeShell> createState() => _AnioHomeShellState();
}

class _AnioHomeShellState extends State<AnioHomeShell> {
  int _destination = 0;

  Widget get _page => switch (_destination) {
        1 => const NewsPage(),
        2 => const AiSummaryPage(),
        3 => const GameCenterPage(),
        4 => const ExtraHubPage(),
        _ => const AnioDashboardPage(),
      };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final layout = AnioBreakpoints.fromWidth(constraints.maxWidth);
          if (layout == AnioLayoutClass.desktop || layout == AnioLayoutClass.tablet) {
            return Scaffold(
              body: Row(
                children: [
                  Expanded(child: _page),
                  NavigationRail(
                    selectedIndex: _destination,
                    onDestinationSelected: (value) => setState(() => _destination = value),
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: const Color(0xFF10233D),
                    selectedIconTheme: const IconThemeData(color: Color(0xFF8ED8FF)),
                    unselectedIconTheme: const IconThemeData(color: Colors.white70),
                    selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    unselectedLabelTextStyle: const TextStyle(color: Colors.white70),
                    destinations: const [
                      NavigationRailDestination(icon: Icon(Icons.home_rounded), label: Text('خانه')),
                      NavigationRailDestination(icon: Icon(Icons.newspaper_rounded), label: Text('اخبار')),
                      NavigationRailDestination(icon: Icon(Icons.summarize_rounded), label: Text('خلاصه')),
                      NavigationRailDestination(icon: Icon(Icons.sports_esports_rounded), label: Text('سرگرمی')),
                      NavigationRailDestination(icon: Icon(Icons.widgets_rounded), label: Text('امکانات')),
                    ],
                  ),
                ],
              ),
            );
          }
          return Stack(
            children: [
              _page,
              if (_destination == 0)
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
            ],
          );
        },
      );
}
