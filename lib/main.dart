import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/signal_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const ForexAIApp());
}

class ForexAIApp extends StatelessWidget {
  const ForexAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ForexAI Bot',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    SignalScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        border: Border(top: BorderSide(color: AppTheme.borderColor, width: 1)),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppTheme.accent,
        unselectedItemColor: AppTheme.textMuted,
        selectedLabelStyle: const TextStyle(fontFamily: 'SpaceMono', fontSize: 10),
        unselectedLabelStyle: const TextStyle(fontFamily: 'SpaceMono', fontSize: 10),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Tableau'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics_rounded), label: 'Analyse'),
          BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: 'Historique'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'Paramètres'),
        ],
      ),
    );
  }
}

// ─── Design System ───────────────────────────────────────────────────────────
class AppTheme {
  // Palette: deep navy terminal + electric cyan + signal green/red
  static const Color bgDeep    = Color(0xFF050C14);   // fond ultra sombre
  static const Color bgCard    = Color(0xFF0D1B2A);   // cartes
  static const Color bgLift    = Color(0xFF112236);   // éléments surélevés
  static const Color accent    = Color(0xFF00E5FF);   // cyan électrique
  static const Color bullish   = Color(0xFF00E676);   // vert achat
  static const Color bearish   = Color(0xFFFF1744);   // rouge vente
  static const Color warning   = Color(0xFFFFAB00);   // orange neutre
  static const Color textPrim  = Color(0xFFE8F4FD);   // texte principal
  static const Color textSec   = Color(0xFF7BA7BC);   // texte secondaire
  static const Color textMuted = Color(0xFF3D6478);   // texte atténué
  static const Color borderColor = Color(0xFF1A3344); // bordures

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bgDeep,
    fontFamily: 'SpaceMono',
    colorScheme: const ColorScheme.dark(
      primary: accent,
      secondary: bullish,
      error: bearish,
      surface: bgCard,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: bgDeep,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'SpaceMono',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textPrim,
        letterSpacing: 1.5,
      ),
      iconTheme: IconThemeData(color: accent),
    ),
    cardTheme: CardThemeData(
      color: bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: borderColor),
      ),
    ),
  );
}
