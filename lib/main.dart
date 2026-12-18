import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/database_factory_initializer.dart';
import 'screens/auth_screen.dart';
import 'screens/marketplace_shell.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "PASTE_apiKey",
      appId: "PASTE_appId",
      messagingSenderId: "PASTE_messagingSenderId",
      projectId: "cars-sells",
      authDomain: "PASTE_authDomain",
      storageBucket: "PASTE_storageBucket",
    ),
  );
  await initializeDatabaseFactory();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..initialize(),
      child: const AutoHubApp(),
    ),
  );
}

class AutoHubApp extends StatelessWidget {
  const AutoHubApp({super.key});

  @override
  Widget build(BuildContext context) => Consumer<AppState>(
    builder: (context, state, _) => MaterialApp(
      title: 'AutoHub',
      debugShowCheckedModeBanner: false,
      themeMode: state.isDark ? ThemeMode.dark : ThemeMode.light,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: state.loading
          ? const _LoadingScreen()
          : state.user == null
          ? const AuthScreen()
          : const MarketplaceShell(),
    ),
  );

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: brightness,
      primary: const Color(0xFF2563EB),
      secondary: const Color(0xFFF59E0B),
      surface: dark ? const Color(0xFF172033) : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF101828)
          : const Color(0xFFF5F7FA),
      cardColor: dark ? const Color(0xFF172033) : Colors.white,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: dark
            ? const Color(0xFF101828)
            : const Color(0xFFF5F7FA),
        foregroundColor: dark ? Colors.white : const Color(0xFF101828),
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF202C40) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: .22)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: .22)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
        ),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.directions_car_filled_rounded,
            size: 52,
            color: Color(0xFF2563EB),
          ),
          SizedBox(height: 18),
          CircularProgressIndicator(),
        ],
      ),
    ),
  );
}
