import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const bool demoMode = true; // flip to false for live API
const String baseUrl = 'http://localhost:8000'; // or 10.0.2.2:8000 on emulator

class ApiClient {
  static Future<Map<String, dynamic>> overview() async {
    if (demoMode) {
      return {
        "cards":[{"title":"Movement Efficiency","value":82},{"title":"Delta","value":"+2 ↑"}],
        "series":[
          {"name":"Strength","points":[["2025-09-01",50.0],["2025-09-02",55.0],["2025-09-03",53.0]]},
          {"name":"Fluidity","points":[["2025-09-01",44.0],["2025-09-02",45.0],["2025-09-03",46.0]]},
          {"name":"Power","points":[["2025-09-01",62.0],["2025-09-02",65.0],["2025-09-03",63.0]]},
          {"name":"Momentum","points":[["2025-09-01",58.0],["2025-09-02",60.0],["2025-09-03",59.0]]}
        ]
      };
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final resp = await http.get(Uri.parse('$baseUrl/data/overview'), headers: {'Authorization':'Bearer $token'});
    if (resp.statusCode != 200) throw Exception('Failed overview');
    return jsonDecode(resp.body);
  }

  static Future<void> createAccount(String email, String password) async {
    if (demoMode) return;
    final resp = await http.post(Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type':'application/json'},
      body: jsonEncode({'email': email, 'password': password})
    );
    if (resp.statusCode != 200) throw Exception('Register failed');
    final data = jsonDecode(resp.body);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', data['token']);
    await prefs.setString('user_id', data['user_id']);
  }

  static Future<void> signIn(String email, String password) async {
    if (demoMode) return;
    final resp = await http.post(Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type':'application/json'},
      body: jsonEncode({'email': email, 'password': password})
    );
    if (resp.statusCode != 200) throw Exception('Login failed');
    final data = jsonDecode(resp.body);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', data['token']);
    await prefs.setString('user_id', data['user_id']);
  }

  static Future<void> logOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user_id');
  }
}
