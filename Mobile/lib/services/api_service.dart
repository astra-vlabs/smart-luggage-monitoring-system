// Talks to the Flask backend. Change [baseUrl] to your PC's LAN IP when
// running on a physical phone (e.g. http://192.168.18.92:5000).

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/device_status.dart';

class ApiService {
  // Default points at the Android emulator's host loopback (10.0.2.2).
  // For a real phone, override this in the in-app Server Settings screen with
  // your PC's LAN IP (e.g. http://192.168.18.92:5000).
  static const String defaultUrl = 'http://10.0.2.2:5000';
  static String baseUrl = defaultUrl;

  static const _prefsKey = 'server_url';

  final _client = http.Client();

  /// Load the saved server URL (call once at startup before runApp).
  static Future<void> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved != null && saved.isNotEmpty) {
      baseUrl = saved;
    }
  }

  /// Persist a new server URL (trims a trailing slash for safety).
  static Future<void> saveBaseUrl(String url) async {
    baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, baseUrl);
  }

  /// Try to reach the backend at [url] (or the current baseUrl). Returns null
  /// on success, or a short human-readable error string on failure.
  Future<String?> testConnection({String? url}) async {
    final target = (url ?? baseUrl).trim().replaceAll(RegExp(r'/+$'), '');
    try {
      final res = await _client
          .get(Uri.parse('$target/api/status'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) return null;
      return 'Server replied ${res.statusCode}';
    } catch (e) {
      return 'No response — check the IP, port, and Wi-Fi';
    }
  }

  Future<DeviceStatus> fetchStatus() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/api/status'))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) {
      throw Exception('Status ${res.statusCode}');
    }
    return DeviceStatus.fromJson(jsonDecode(res.body));
  }

  Future<Map<String, dynamic>> fetchLocation() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/api/location'))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) {
      throw Exception('Status ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<List<LuggageNotification>> fetchNotifications() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/api/notifications'))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) {
      throw Exception('Status ${res.statusCode}');
    }
    final List data = jsonDecode(res.body);
    return data
        .map((e) => LuggageNotification.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> fetchSummary() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/api/summary'))
        .timeout(const Duration(seconds: 5));
    if (res.statusCode != 200) {
      throw Exception('Status ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
