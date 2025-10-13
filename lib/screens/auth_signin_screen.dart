import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../api_client.dart';
import 'dashboard_screen.dart';

class AuthSignInScreen extends StatefulWidget {
  const AuthSignInScreen({super.key});
  @override
  State<AuthSignInScreen> createState() => _AuthSignInScreenState();
}

class _AuthSignInScreenState extends State<AuthSignInScreen> {
  final email = TextEditingController(text: 'demo@example.com');
  final password = TextEditingController(text: 'password');
  bool loading = false; String? status;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Glass(child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
            TextField(controller: password, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: loading ? null : () async {
                setState(()=>loading=true); status=null;
                try {
                  await ApiClient.signIn(email.text, password.text);
                  status = 'Signed in ✓';
                  if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
                } catch (e) { status = 'Failed'; }
                setState(()=>loading=false);
              },
              child: Text(loading ? 'Signing in…' : 'Sign in'),
            ),
            if (status != null) Padding(padding: const EdgeInsets.only(top:8), child: Text(status!, style: TextStyle(color: status=='Signed in ✓' ? Colors.green : Colors.red))),
          ]),
        )),
      ),
    );
  }
}
