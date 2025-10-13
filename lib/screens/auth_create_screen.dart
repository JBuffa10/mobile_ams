import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../api_client.dart';
import 'dashboard_screen.dart';

class AuthCreateScreen extends StatefulWidget {
  const AuthCreateScreen({super.key});
  @override
  State<AuthCreateScreen> createState() => _AuthCreateScreenState();
}

class _AuthCreateScreenState extends State<AuthCreateScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false; String? status;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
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
                  await ApiClient.createAccount(email.text, password.text);
                  status = 'Created ✓';
                  if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
                } catch (e) { status = 'Failed'; }
                setState(()=>loading=false);
              },
              child: Text(loading ? 'Creating…' : 'Create'),
            ),
            if (status != null) Padding(padding: const EdgeInsets.only(top:8), child: Text(status!, style: TextStyle(color: status=='Created ✓' ? Colors.green : Colors.red))),
          ]),
        )),
      ),
    );
  }
}
