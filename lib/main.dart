import 'package:flutter/material.dart';
import 'pages/splash_page.dart';
import 'prefs.dart';
import 'stats_service.dart';
import 'widgets/app_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.load();
  StatsService.recordAppOpen();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Prefs.revision,
        builder: (_, __, ___) => MaterialApp(
          title: appTitle,
          debugShowCheckedModeBanner: false,
          theme: Prefs.palette.toThemeData(),
          home: const SplashPage(),
        ),
      );
}
