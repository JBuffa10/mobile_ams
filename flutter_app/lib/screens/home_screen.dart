import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import 'auth_create.dart';
import 'auth_login.dart';
import 'dashboard.dart';

const bg = Color(0xFF0D1214);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: bg);
    return Theme(
      data: theme,
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              // 🔹 EBA Logo in the center
              Center(
                child: ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [Colors.white, Colors.white70, Colors.orangeAccent],
                  ).createShader(
                    Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                  ),
                  child: const Text(
                    "Elite Baseball",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 128, // twice as big
                      fontStyle: FontStyle.italic, // italicized
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          offset: Offset(0, 0),
                          blurRadius: 5,
                          color: Colors.yellowAccent,
                        ),
                        Shadow(
                          offset: Offset(0, 0),
                          blurRadius: 10,
                          color: Colors.yellowAccent,
                        ),
                        Shadow(
                          offset: Offset(4, 4),
                          blurRadius: 8,
                          color: Colors.black54, // 3D depth
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // 🔹 Existing Welcome text + buttons
              const Text('Welcome',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'Create an account or sign in. You can also continue in demo mode.',
                style: TextStyle(color: Colors.white70),
              ),
              Glass(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                      backgroundColor: Colors.white70,
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CreateAccountPage())),
                      child: const Text(
                        'Create account',
                        style: TextStyle(color: Colors.black87),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.orangeAccent),
                      ),
                      onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AuthLoginScreen())),
                      child: const Text(
                      'Sign in',
                      style: TextStyle(color: Colors.orangeAccent),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DashboardScreen())),
                      child: const Text(
                        'Continue in demo mode →',
                        style: TextStyle(color: Colors.orangeAccent),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
