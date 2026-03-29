import 'package:flutter/material.dart';
import 'package:turfio/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  
  bool _isLoading = false;
  String _selectedRole = 'player';

  Future<void> _handleAuth(bool isLogin) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter both email and password')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (isLogin) {
        await _authService.signIn(email: email, password: password);
      } else {
        await _authService.signUp(email: email, password: password, role: _selectedRole);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isLogin ? 'Login Successful!' : 'Account Created!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: theme.colorScheme.primary.withAlpha(25), shape: BoxShape.circle),
                  child: Icon(Icons.sports_soccer, size: 64, color: theme.colorScheme.primary),
                ),
                const SizedBox(height: 32),
                const Text('Welcome to TurfFlow', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Sign in to manage your turf bookings', style: TextStyle(color: Colors.grey, fontSize: 16)),
                const SizedBox(height: 48),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 20, offset: Offset(0, 10))],
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 50,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedRole = 'player'),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _selectedRole == 'player' ? theme.colorScheme.primary : Colors.transparent,
                                    borderRadius: BorderRadius.circular(25),
                                    boxShadow: _selectedRole == 'player' ? const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))] : [],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text('I want to Play', style: TextStyle(fontWeight: FontWeight.bold, color: _selectedRole == 'player' ? Colors.white : Colors.grey)),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedRole = 'owner'),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _selectedRole == 'owner' ? theme.colorScheme.primary : Colors.transparent,
                                    borderRadius: BorderRadius.circular(25),
                                    boxShadow: _selectedRole == 'owner' ? const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))] : [],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text('I want to Host', style: TextStyle(fontWeight: FontWeight.bold, color: _selectedRole == 'owner' ? Colors.white : Colors.grey)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      TextField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          hintText: 'Email',
                          prefixIcon: const Icon(Icons.email_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          filled: true, fillColor: const Color(0xFFF5F5F5),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController, obscureText: true,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          filled: true, fillColor: const Color(0xFFF5F5F5),
                        ),
                      ),
                      const SizedBox(height: 32),

                      if (_isLoading)
                        const CircularProgressIndicator()
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ElevatedButton(
                              onPressed: () => _handleAuth(true),
                              style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                              child: const Text('Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(height: 16),
                            const Text('Select a role above when creating an account', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => _handleAuth(false),
                              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                              child: const Text('Create Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
