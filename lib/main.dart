import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'state/app_state.dart';
import 'ui/chat_page.dart';
import 'ui/colors.dart';
import 'ui/image_page.dart';
import 'ui/settings_page.dart';
import 'ui/video_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(AisyriaApp(prefs: prefs));
}

class AisyriaApp extends StatelessWidget {
  const AisyriaApp({super.key, required this.prefs});
  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (_) => AppState(prefs),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Aisyria',
          theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
          locale: const Locale('ar', 'SY'),
          supportedLocales: const [Locale('ar', 'SY')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const HomeShell(),
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;
  static const _pages = [ChatPage(), ImagePage(), VideoPage(), SettingsPage()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: IndexedStack(index: _i, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _i,
        onTap: (v) => setState(() => _i = v),
        type: BottomNavigationBarType.fixed,
        backgroundColor: kBg2,
        selectedItemColor: kGold,
        unselectedItemColor: kDim,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat_rounded), label: 'محادثة'),
          BottomNavigationBarItem(icon: Icon(Icons.image_rounded), label: 'صور'),
          BottomNavigationBarItem(icon: Icon(Icons.movie_rounded), label: 'فيديو'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'إعدادات'),
        ],
      ),
    );
  }
}

