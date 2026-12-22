import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'prefs.dart';
import 'widgets/app_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.load();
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
          home: const HomePage(),
        ),
      );
}
