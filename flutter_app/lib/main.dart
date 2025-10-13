import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/auth_login.dart';     // <- add
import 'screens/dashboard.dart';      // <- add

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),              // keep Home as entry
      routes: {
        '/login': (_) => const AuthLoginScreen(),
        '/dashboard': (_) => const DashboardScreen(),
      },
      // nice safety net if a bad route name is used
      onUnknownRoute: (_) =>
          MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }
}
