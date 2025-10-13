import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../api_client.dart';
import 'dashboard.dart';

class AuthLoginScreen extends StatefulWidget {
  const AuthLoginScreen({super.key});
  @override
  State<AuthLoginScreen> createState() => _AuthLoginScreenState();
}

class _AuthLoginScreenState extends State<AuthLoginScreen> {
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
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading ? null : _handleSignIn,
                child: _loading
                    ? const CircularProgressIndicator()
                    : const Text('Sign in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
