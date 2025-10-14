import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../api_client.dart';
// 'dashboard.dart' is navigated to via named routes; no direct import needed here.

class AuthLoginScreen extends StatelessWidget {
  const AuthLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      inputDecorationTheme: const InputDecorationTheme(
        labelStyle: TextStyle(color: Colors.white70),
        hintStyle: TextStyle(color: Colors.white54),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white70),
        ),
      ),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0B0E10), // near-black
                Color(0xFF0D1214), // app bg tone
                Color(0xFF11161A), // deep grey
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Target 30% width, but keep within sensible min/max bounds
                  final double target = constraints.maxWidth * 0.3;
                  final double panelWidth = target.clamp(320.0, 560.0);
                  return SizedBox(
                    width: panelWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          // Stronger primary glow
                          BoxShadow(
                            color: Colors.white.withOpacity(0.28),
                            blurRadius: 48,
                            spreadRadius: 8,
                          ),
                          // Wider soft halo for depth
                          BoxShadow(
                            color: Colors.white.withOpacity(0.12),
                            blurRadius: 80,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Glass(
                        padding: const EdgeInsets.all(20),
                        child: const _LoginForm(),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();
  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final TextEditingController emailController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    setState(() => _loading = true);
    try {
      await ApiClient.login(emailController.text.trim(), ''); // password ignored for now

      final uid = await ApiClient.getSavedUserId();
      if (uid == null) {
        throw Exception('No user id available (not logged in)');
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          cursorColor: Colors.white,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Email',
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _handleSignIn,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white,
            ),
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sign in'),
          ),
        ),
      ],
    );
  }
}
