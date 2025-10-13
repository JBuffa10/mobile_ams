// lib/api_client.dart
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart'; // for kIsWeb & debugPrint
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// NEW: pull in API_BASE_URL from --dart-define
import 'config/env.dart';

/// Toggle demo quickly (true = no network; return canned data)
const bool demoMode = false;

/// Compute the base URL:
String _computeBaseUrl() {
  // Prefer the dart-define if provided
  final fromEnv = Env.apiBaseUrl.trim();
  if (fromEnv.isNotEmpty) {
    // strip trailing slash for safety
    return fromEnv.endsWith('/') ? fromEnv.substring(0, fromEnv.length - 1) : fromEnv;
  }
  // Fallbacks for local-only backends
  if (kIsWeb) return 'http://localhost:8001'; // (avoid colliding with the dev server on 8000)
  return Platform.isAndroid ? 'http://10.0.2.2:8000' : 'http://localhost:8000';
}

// final String baseUrl = _computeBaseUrl();
final String baseUrl = (() {
  final v = _computeBaseUrl();
  assert(() {                      // only runs in debug builds
    debugPrint('🔍 API Base URL = $v');
    return true;
  }());
  return v;
})();

/// Base URL per platform/emulator:
/// - Web / iOS simulator / desktop: http://localhost:8000
/// - Android emulator:               http://10.0.2.2:8000
// final String baseUrl = kIsWeb
//     ? 'http://localhost:8000'
//     : (Platform.isAndroid ? 'http://10.0.2.2:8000' : 'http://localhost:8000');



class ApiClient {
  // ---- Lightweight auth storage (optional, useful for future JWT flows) ----
  static const _kToken = 'token';
  static const _kUserId = 'user_id';

  static Future<void> saveAuth(String token, int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setInt(_kUserId, userId);
  }

  static Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUserId);
  }

  static Future<String?> get token async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kToken);
  }

  static Future<int?> get userId async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kUserId);
  }

  // ---- Users ----

  /// Register a user. Matches your Postgres table:
  /// app.users(user_id BIGINT, first_name TEXT, last_name TEXT, birthdate DATE, email CITEXT, created_at TIMESTAMPTZ)
  ///
  /// Returns the created/updated row:
  /// { user_id, email, first_name, last_name, birthdate, created_at }
  static Future<Map<String, dynamic>> register({
    required String email,
    required String firstName,
    required String lastName,
    String? birthdate, // "YYYY-MM-DD" or null
  }) async {
    if (demoMode) {
      // Simulated success payload for demo mode
      return {
        "user_id": 1,
        "email": email,
        "first_name": firstName,
        "last_name": lastName,
        "birthdate": birthdate,
        "created_at": DateTime.now().toIso8601String(),
      };
    }

    final body = {
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      if (birthdate != null && birthdate.isNotEmpty) 'birthdate': birthdate,
    };

    final resp = await http
        .post(
          Uri.parse('$baseUrl/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode != 201) {
      throw Exception('Registration failed: ${resp.statusCode} ${resp.body}');
    }

    final map = jsonDecode(resp.body) as Map<String, dynamic>;

    // If your API later returns a token/user_id, you can persist it here.
    // Example:
    final dynamic rawId = map['user_id'];
    final int? uid = rawId is int ? rawId : int.tryParse('$rawId');
    if (uid == null) throw Exception('Registration succeeded but user_id missing');
    if (uid != null) await saveAuth('<token-if-any>', uid);

    return map;
  }

  // ---------- Login ----------
  static Future<Map<String, dynamic>> login(String email, String _passwordIgnored) async {
    final resp = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email}), // password not used by backend yet
        )
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode == 404) {
      throw Exception('No account found for that email.');
    }
    if (resp.statusCode != 200) {
      throw Exception('Login failed: ${resp.statusCode} ${resp.body}');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final user = (data['user'] ?? {}) as Map<String, dynamic>;
    final dynamic rawId = user['user_id'];
    final int? userId = rawId is int ? rawId : int.tryParse('$rawId');

    if (userId == null) {
      throw Exception('Login succeeded but user_id missing');
    }

    // Persist
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kUserId, userId);
    await prefs.setString('user_email', user['email']?.toString() ?? '');

    // Return a backward-compatible shape (some callers expect top-level user_id)
    final normalized = {
      ...data,
      'user_id': userId,
      'token': data['token'] ?? '',
    };

    debugPrint('✅ Saved user_id: $userId');
    return normalized;
  }

  // Save user_id (and token if you add JWT later)
  static Future<void> saveAuthIfPresent(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final user = (data['user'] ?? {}) as Map<String, dynamic>;
    final dynamic rawId = user['user_id'];
    final int? userId = rawId is int ? rawId : int.tryParse('$rawId');

    if (userId != null) {
      await prefs.setInt('user_id', userId);
      await prefs.setString('user_email', user['email']?.toString() ?? '');
      debugPrint('✅ Saved user_id: $userId');
    }

    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await prefs.setString('auth_token', token);
    }
  }


  /// Read user_id as int, migrating any legacy String to int.
  static Future<int?> getSavedUserId() async {
    final prefs = await SharedPreferences.getInstance();

    final int? uidInt = prefs.getInt(_kUserId);
    if (uidInt != null) return uidInt;

    final String? uidStr = prefs.getString(_kUserId);
    if (uidStr != null) {
      final int? parsed = int.tryParse(uidStr);
      if (parsed != null) {
        await prefs.setInt(_kUserId, parsed); // migrate
        debugPrint('🔧 Migrated user_id to int: $parsed');
        return parsed;
      }
    }
    return null;
  }

  /// Standard headers; add x-user-id (quick path) or Authorization later.
  static Future<Map<String, String>> authHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final h = <String, String>{'Content-Type': 'application/json'};

    final uid = prefs.getInt(_kUserId);
    if (uid != null) h['x-user-id'] = uid.toString();

    final tok = prefs.getString(_kToken);
    if (tok != null && tok.isNotEmpty) h['Authorization'] = 'Bearer $tok';

    return h;
  }

  // ---- Force Plate Performance Metrics ----
  static Future<Map<String, dynamic>> getFPMetrics({required int userId}) async {
    if (demoMode) {
      return {
        "strength": 55,
        "fluidity": 45,
        "power": 65,
        "momentum": 60,
        "updated_at": DateTime.now().toIso8601String(),
      };
    }

    final t = await token; // optional if you later add JWTs
    final resp = await http.get(
      Uri.parse('$baseUrl/users/$userId/fp_metrics'),
      headers: {
        if (t != null && t.isNotEmpty) 'Authorization': 'Bearer $t',
      },
    );

    if (resp.statusCode != 200) {
      throw Exception('Fetch metrics failed: ${resp.statusCode} ${resp.body}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }


  // ---- Dashboard data (used by your UI) ----

  /// Returns the overview data your dashboard expects.
  /// If demoMode is true, returns canned data.
  static Future<Map<String, dynamic>> overview() async {
    if (demoMode) {
      // keep your existing demo data shape
      return {
        "cards": [
          {"title": "Strength", "value": 55, "unit": ""},
          {"title": "Fluidity", "value": 45, "unit": ""},
          {"title": "Power", "value": 65, "unit": ""},
          {"title": "Momentum", "value": 60, "unit": ""},
        ],
        "series": [
          {"name": "Strength", "points": [[DateTime.now().toIso8601String().split('T').first, 55.0]]},
          {"name": "Fluidity", "points": [[DateTime.now().toIso8601String().split('T').first, 45.0]]},
          {"name": "Power",     "points": [[DateTime.now().toIso8601String().split('T').first, 65.0]]},
          {"name": "Momentum",  "points": [[DateTime.now().toIso8601String().split('T').first, 60.0]]},
        ],
      };
    }

    final uid = await userId; // saved during login
    if (uid == null) throw Exception('No user id available (not logged in)');

    final m = await getFPMetrics(userId: uid);

    // Adapt to the dashboard's expected structure
    double toD(n) => (n as num).toDouble();
    final today = DateTime.now().toIso8601String().split('T').first;

    return {
      "cards": [
        {"title": "Strength", "value": m["strength"], "unit": ""},
        {"title": "Fluidity", "value": m["fluidity"], "unit": ""},
        {"title": "Power", "value": m["power"], "unit": ""},
        {"title": "Momentum", "value": m["momentum"], "unit": ""},
      ],
      "series": [
        {"name":"Strength","points":[[today, toD(m["strength"])]]},
        {"name":"Fluidity","points":[[today, toD(m["fluidity"])]]},
        {"name":"Power","points":[[today, toD(m["power"])]]},
        {"name":"Momentum","points":[[today, toD(m["momentum"])]]},
      ],
    };
  }

}
