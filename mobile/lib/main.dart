import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'api_service.dart';
import 'auth_provider.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'video_player_screen.dart';
import 'dashboard_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ApiService()),
      ],
      child: const MovieBoxProApp(),
    ),
  );
}

class MovieBoxProApp extends StatelessWidget {
  const MovieBoxProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MovieBox Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0B0B0E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914), // MovieBox Pro Red
          secondary: Color(0xFFFFB800), // VIP Gold
          surface: Color(0xFF14141B),
          background: Color(0xFF0B0B0E),
          onPrimary: Colors.white,
        ),
        cardTheme: const CardTheme(
          color: Color(0xFF181822),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B0B0E),
          elevation: 0,
          scaffoldLineWidth: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF121218),
          selectedItemColor: Color(0xFFE50914),
          unselectedItemColor: Color(0xFF8A8A9E),
          type: BottomNavigationBarType.fixed,
        ),
      ),
      home: const AppRouter(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const HomeScreen(),
        '/dashboard': (_) => const DashboardScreen(),
      },
    );
  }
}

class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (auth.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (auth.isAuthenticated) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
