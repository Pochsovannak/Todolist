import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = "https://nubbtodoapi.kode4u.tech/api";

  static Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  static Future<Map<String, String>> _authHeaders() async {
    final prefs = await _prefs();
    final token = prefs.getString('token');
    final headers = {'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty)
      headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  static Future<bool> register(String username, String password) async {
    try {
      final res = await http.post(
        Uri.parse("$baseUrl/auth.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "action": "register",
          "username": username,
          "password": password,
        }),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> login(String username, String password) async {
    try {
      final res = await http.post(
        Uri.parse("$baseUrl/auth.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "action": "login",
          "username": username,
          "password": password,
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map) {
          final token = data['token'] ?? data['access_token'];
          if (token != null && token is String && token.isNotEmpty) {
            final prefs = await _prefs();
            await prefs.setString('token', token);
          }
        }
        return true;
      }
    } catch (_) {
      // ignore
    }
    return false;
  }

  static Future<List> getTodos() async {
    try {
      final headers = await _authHeaders();
      final res = await http.get(
        Uri.parse("$baseUrl/todos.php"),
        headers: headers,
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        List result = [];
        if (data is List)
          result = List.from(data);
        else if (data is Map) {
          // common server keys
          if (data['todos'] is List)
            result = List.from(data['todos']);
          else if (data['data'] is List)
            result = List.from(data['data']);
          else if (data['results'] is List)
            result = List.from(data['results']);
          else
            result = [data];
        }
        try {
          final prefs = await _prefs();
          await prefs.setString('local_todos', jsonEncode(result));
        } catch (_) {}
        return result;
      }
    } catch (_) {
      // ignore
    }

    return [];
  }

  static Future<bool> addTodo({
    required String title,
    required String description,
    required String date,
    required String priority,
  }) async {
    try {
      final headers = await _authHeaders();
      final res = await http.post(
        Uri.parse("$baseUrl/todos.php"),
        headers: headers,
        body: jsonEncode({
          "title": title,
          "description": description,
          "date": date,
          "priority": priority,
        }),
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return true;
      } else {
        // Helpful debug info when create fails
        print('addTodo failed: ${res.statusCode} ${res.body}');
        return false;
      }
    } catch (e) {
      print('addTodo exception: $e');
      return false;
    }
  }

  static Future<bool> deleteTodo(int id, [Map<String, dynamic>? todo]) async {
    try {
      // Always save to local history immediately so 'Done' stores the task locally even when offline.
      if (todo != null) await _saveToHistory(todo);

      final headers = await _authHeaders();
      final res = await http.delete(
        Uri.parse("$baseUrl/todos.php"),
        headers: headers,
        body: jsonEncode({"id": id}),
      );

      final ok = res.statusCode == 200;
      return ok;
    } catch (e) {
      print('deleteTodo exception: $e');
      return false;
    }
  }

  // Save a todo entry into a local history list in SharedPreferences
  static Future<void> _saveToHistory(Map<String, dynamic> todo) async {
    try {
      final prefs = await _prefs();
      final histStr = prefs.getString('history') ?? '[]';
      final List hist = jsonDecode(histStr) as List;
      // Remove any existing entry with same original id to avoid duplicates
      hist.removeWhere(
        (e) => e is Map && e['id']?.toString() == todo['id']?.toString(),
      );

      // Store a sanitized version with primitive types and a deleted timestamp
      final Map<String, dynamic> safe = {
        'id': todo['id'],
        'title': todo['title']?.toString() ?? '',
        'description': todo['description']?.toString() ?? '',
        'date': todo['date']?.toString() ?? '',
        'priority': todo['priority']?.toString() ?? 'medium',
        'deleted_at': DateTime.now().toIso8601String(),
      };

      hist.add(safe);
      await prefs.setString('history', jsonEncode(hist));
    } catch (e) {
      // ignore errors saving to history but log for debugging
      print('Failed to save todo to history: $e');
    }
  }

  // Retrieve locally saved history todos
  static Future<List> getHistoryTodos() async {
    try {
      final prefs = await _prefs();
      final histStr = prefs.getString('history') ?? '[]';
      final List hist = jsonDecode(histStr) as List;
      // Return newest entries first
      return List.from(hist.reversed);
    } catch (_) {
      return [];
    }
  }

  // Save a full todos list to local cache
  static Future<void> saveLocalTodos(List todos) async {
    try {
      final prefs = await _prefs();
      await prefs.setString('local_todos', jsonEncode(todos));
    } catch (e) {
      print('Failed to save local todos: $e');
    }
  }

  // Load locally cached todos
  static Future<List> getLocalTodos() async {
    try {
      final prefs = await _prefs();
      final str = prefs.getString('local_todos') ?? '[]';
      final List list = jsonDecode(str) as List;
      return List.from(list);
    } catch (e) {
      print('Failed to load local todos: $e');
      return [];
    }
  }

  /// Public helper to save a single todo entry into history (awaitable).
  static Future<void> saveToHistory(Map<String, dynamic> todo) async {
    await _saveToHistory(todo);
  }

  // Remove a specific entry from history by original id
  static Future<void> removeFromHistory(dynamic id) async {
    try {
      final prefs = await _prefs();
      final histStr = prefs.getString('history') ?? '[]';
      final List hist = jsonDecode(histStr) as List;
      // Compare ids as strings so int/string mismatches won't prevent removal
      hist.removeWhere(
        (e) => e is Map && e['id']?.toString() == id?.toString(),
      );
      await prefs.setString('history', jsonEncode(hist));
    } catch (e) {
      print('Failed to remove entry from history: $e');
    }
  }

  static Future<bool> updateTodo({
    required int id,
    required String title,
    required String description,
    required String date,
    required String priority,
  }) async {
    try {
      final headers = await _authHeaders();
      final res = await http.put(
        Uri.parse("$baseUrl/todos.php"),
        headers: headers,
        body: jsonEncode({
          "id": id,
          "title": title,
          "description": description,
          "date": date,
          "priority": priority,
        }),
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return true;
      } else {
        // Debug info when update fails
        print('updateTodo failed: ${res.statusCode} ${res.body}');
        return false;
      }
    } catch (e) {
      print('updateTodo exception: $e');
      return false;
    }
  }

  static Future<void> logout() async {
    final prefs = await _prefs();
    await prefs.remove('token');
  }
}
