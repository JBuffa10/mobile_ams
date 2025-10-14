import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../api_client.dart';
import 'dashboard.dart';

class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _birthdateController = TextEditingController(); // "YYYY-MM-DD"

  bool _loading = false;
  String? _status;

  @override
  void dispose() {
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _birthdateController.dispose();
    super.dispose();
  }

  // Remove zero-width/BOM characters, trim, lowercase
  String _cleanEmail(String s) =>
      s.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '').trim().toLowerCase();

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final initial = DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      _birthdateController.text = picked.toIso8601String().split('T').first;
      setState(() {}); // refresh UI if needed
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _cleanEmail(_emailController.text);
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    final dob = _birthdateController.text.trim();

    setState(() {
      _loading = true;
      _status = null;
    });

    try {
      final res = await ApiClient.register(
        email: email,
        firstName: first,
        lastName: last,
        birthdate: dob.isEmpty ? null : dob,
      );

      // Optional: show a quick toast/snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Welcome ${res['first_name'] ?? first}!')),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Registration failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_status!), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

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
        suffixIconColor: Colors.white70,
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
                Color(0xFF0B0E10),
                Color(0xFF0D1214),
                Color(0xFF11161A),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double target = constraints.maxWidth * 0.3;
                  final double panelWidth = target.clamp(320.0, 560.0);
                  return SizedBox(
                    width: panelWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.28),
                            blurRadius: 48,
                            spreadRadius: 8,
                          ),
                          BoxShadow(
                            color: Colors.white.withOpacity(0.12),
                            blurRadius: 80,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Glass(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _emailController,
                                decoration: const InputDecoration(labelText: 'Email'),
                                keyboardType: TextInputType.emailAddress,
                                style: const TextStyle(color: Colors.white),
                                cursorColor: Colors.white,
                                validator: (v) {
                                  final s = (v ?? '').trim();
                                  if (s.isEmpty) return 'Email required';
                                  if (!s.contains('@')) return 'Enter a valid email';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _firstNameController,
                                decoration: const InputDecoration(labelText: 'First name'),
                                style: const TextStyle(color: Colors.white),
                                cursorColor: Colors.white,
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _lastNameController,
                                decoration: const InputDecoration(labelText: 'Last name'),
                                style: const TextStyle(color: Colors.white),
                                cursorColor: Colors.white,
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _birthdateController,
                                decoration: InputDecoration(
                                  labelText: 'Birthdate (YYYY-MM-DD)',
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.calendar_today),
                                    onPressed: _pickBirthdate,
                                  ),
                                ),
                                readOnly: true,
                                onTap: _pickBirthdate,
                                style: const TextStyle(color: Colors.white),
                                cursorColor: Colors.white,
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _loading ? null : _submit,
                                  style: ElevatedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                  ),
                                  child: _loading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Text('Create Account'),
                                ),
                              ),
                              if (_status != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    _status!,
                                    style: TextStyle(
                                      color: _status!.startsWith('Registration failed')
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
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
