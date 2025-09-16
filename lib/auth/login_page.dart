import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../app_config.dart';
import '../utils/validation_utils.dart';
import 'auth_repository.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  bool _obscure = true;
  final _repo = AuthRepository();

  InputDecoration _inputDec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.primary),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      );

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.login(_emailCtrl.text.trim(), _passCtrl.text.trim());
      nav.pushNamedAndRemoveUntil('/home', (_) => false);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Login error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      print('=== Google Sign-In Debug ===');
      print('Android Client ID: ${AppConfig.googleAndroidClientId}');
      print('Web Client ID: ${AppConfig.googleWebClientId}');
      
      final google = GoogleSignIn(
        scopes: const ['email', 'profile'],
        // Do not set clientId on Android; only set serverClientId (Web client ID) to receive idToken
        serverClientId: AppConfig.googleWebClientId.isNotEmpty ? AppConfig.googleWebClientId : null,
      );
      
      print('GoogleSignIn instance created');
      final acc = await google.signIn();
      print('Sign-in result: $acc');
      
      if (acc == null) {
        print('User cancelled sign-in');
        return;
      }
      
      final auth = await acc.authentication;
      print('Authentication: ${auth.idToken != null ? "ID Token available" : "No ID Token"}');
      
      final idToken = auth.idToken;
      if (idToken == null) throw 'Could not obtain Google idToken (missing serverClientId or Play services)';
      
      print('Calling backend with ID Token');
      await _repo.googleLogin(idToken);
      nav.pushNamedAndRemoveUntil('/home', (_) => false);
    } catch (e) {
      print('Google Sign-In Error: $e');
      messenger.showSnackBar(SnackBar(content: Text('Google Sign-In error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [brand, brand.withOpacity(0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 12),
                  Icon(Icons.local_pizza, color: Colors.white.withOpacity(0.95), size: 56),
                  const SizedBox(height: 8),
                  const Text('Welcome back', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Sign in to continue ordering', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 20),

                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _emailCtrl,
                              decoration: _inputDec('Email', Icons.email_outlined),
                              keyboardType: TextInputType.emailAddress,
                              validator: ValidationUtils.validateEmail,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _passCtrl,
                              decoration: _inputDec('Password', Icons.lock_outline).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, color: brand),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              obscureText: _obscure,
                              // validator: ValidationUtils.validatePassword,
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: brand,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _loading ? null : _login,
                                child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Sign in'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: brand,
                                  side: BorderSide(color: brand),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _loading ? null : _loginWithGoogle,
                                icon: const Icon(Icons.g_mobiledata, size: 28),
                                label: const Text('Sign in with Google'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pushNamed('/signup'),
                                  child: const Text('Create account'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pushNamed('/forgot'),
                                  child: const Text('Forgot password?'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
} 