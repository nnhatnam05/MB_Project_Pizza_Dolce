import 'package:flutter/material.dart';
import '../utils/validation_utils.dart';
import 'auth_repository.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../app_config.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _pass = TextEditingController();
  final _confirmPass = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  bool _obscure = true;
  bool _obscureConfirm = true;
  final _repo = AuthRepository();

  InputDecoration _inputDec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.primary),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _repo.signup(_email.text.trim(), _name.text.trim(), _pass.text.trim());
      if (!mounted) return;
      Navigator.of(context).pushNamed('/verify', arguments: {
        'email': _email.text.trim(),
        'fullName': _name.text.trim(),
        'password': _pass.text.trim(),
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sign up error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signupWithGoogle() async {
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final google = GoogleSignIn(
        scopes: const ['email', 'profile'],
        // On Android, only provide serverClientId (Web client ID) to receive idToken
        serverClientId: AppConfig.googleWebClientId.isNotEmpty ? AppConfig.googleWebClientId : null,
      );
      final acc = await google.signIn();
      if (acc == null) return; // user cancelled
      final auth = await acc.authentication;
      final idToken = auth.idToken;
      if (idToken == null) {
        throw 'Could not get Google idToken. Check serverClientId (Web client ID) and Play Services.';
      }
      await _repo.googleLogin(idToken);
      nav.pushNamedAndRemoveUntil('/home', (_) => false);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Google Sign-Up error: $e')));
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
          gradient: LinearGradient(colors: [brand, brand.withOpacity(0.85)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('Create account', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _email,
                              decoration: _inputDec('Email', Icons.email_outlined),
                              keyboardType: TextInputType.emailAddress,
                              validator: ValidationUtils.validateEmail,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _name,
                              decoration: _inputDec('Full name', Icons.person_outline),
                              validator: ValidationUtils.validateName,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _pass,
                              decoration: _inputDec('Password', Icons.lock_outline).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, color: brand),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              obscureText: _obscure,
                              validator: ValidationUtils.validatePassword,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _confirmPass,
                              decoration: _inputDec('Confirm password', Icons.lock_outline).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(_obscureConfirm ? Icons.visibility : Icons.visibility_off, color: brand),
                                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                ),
                              ),
                              obscureText: _obscureConfirm,
                              validator: (value) => ValidationUtils.validateConfirmPassword(value, _pass.text),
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
                                onPressed: _loading ? null : _submit,
                                child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Send verification code'),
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
                                onPressed: _loading ? null : _signupWithGoogle,
                                icon: const Icon(Icons.g_mobiledata, size: 28),
                                label: const Text('Sign up with Google'),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back to Sign in', style: TextStyle(color: Colors.white)),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
} 