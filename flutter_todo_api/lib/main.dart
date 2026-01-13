import 'package:flutter/material.dart';
import 'login.dart';
import 'todo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static Future<bool> _hasAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: FutureBuilder<bool>(
        future: _hasAccount(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final hasAccount = snapshot.data == true;
          // If an account exists, show the Todo screen directly; otherwise show Login
          return hasAccount ? const TodoScreen() : const LoginScreen();
        },
      ),
    );
  }
}
