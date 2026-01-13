import 'package:flutter/material.dart';
import 'api.dart';
import 'register.dart';
import 'getstart.dart';
import 'todo.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;

  void _login() async {
    setState(() => _isLoading = true);
    // Ensure your ApiService is correctly defined in api.dart
    bool ok = await ApiService.login(_userCtrl.text, _passCtrl.text);
    setState(() => _isLoading = false);

    if (ok && mounted) {
      // If this login follows a fresh registration, show the GetStart welcome flow once.
      try {
        final prefs = await SharedPreferences.getInstance();
        final showGetStart =
            prefs.getBool('show_getstart_after_login') ?? false;
        if (showGetStart) {
          await prefs.remove('show_getstart_after_login');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const GetStartScreen()),
          );
          return;
        }
      } catch (_) {}

      // For existing accounts (or when the flag is not set), skip GetStart and go straight to todos
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TodoScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // --- LOGO SECTION ---
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    'https://img.icons8.com/fluent/1200/microsoft-todo-2019.jpg', // REPLACE WITH YOUR LOGO URL
                    height: 100,
                    width: 100,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const SizedBox(
                        height: 100,
                        width: 100,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.playlist_add_check_circle,
                        size: 80,
                        color: Colors.black,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // --- HEADER SECTION ---
                const Text(
                  "Welcome ",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),

                const SizedBox(height: 48),

                // --- INPUT FIELDS ---
                _buildTextField("Username", _userCtrl, Icons.alternate_email),
                const SizedBox(height: 20),
                _buildTextField(
                  "Password",
                  _passCtrl,
                  Icons.lock_outline,
                  isPass: true,
                ),

                const SizedBox(height: 40),

                // --- LOGIN BUTTON ---
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _isLoading ? null : _login,
                    child:
                        _isLoading
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text(
                              "Continue",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                  ),
                ),

                const SizedBox(height: 24),

                // --- FOOTER ---
                TextButton(
                  onPressed:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                      children: [
                        TextSpan(text: "New here? "),
                        TextSpan(
                          text: "Create Account",
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Helper Widget for TextFields
  Widget _buildTextField(
    String hint,
    TextEditingController ctrl,
    IconData icon, {
    bool isPass = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
      ),
      child: TextField(
        controller: ctrl,
        obscureText: isPass,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: Colors.grey[400], size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 16,
          ),
        ),
      ),
    );
  }
}
