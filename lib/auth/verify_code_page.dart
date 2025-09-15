import 'package:flutter/material.dart';
import 'auth_repository.dart';

class VerifyCodePage extends StatefulWidget {
  const VerifyCodePage({super.key});

  @override
  State<VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends State<VerifyCodePage> {
  final codeCtrl = TextEditingController();
  bool loading = false;
  final repo = AuthRepository();

  @override
  Widget build(BuildContext context) {
    final args = (ModalRoute.of(context)?.settings.arguments ?? {}) as Map;
    final email = (args['email'] ?? '') as String;
    final fullName = (args['fullName'] ?? '') as String;
    final password = (args['password'] ?? '') as String;

    Future<void> verify() async {
      setState(() => loading = true);
      final nav = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      try {
        await repo.verifySignup(email, fullName, password, codeCtrl.text.trim());
        messenger.showSnackBar(const SnackBar(content: Text('Đăng ký thành công')));
        nav.popUntil((route) => route.settings.name == '/login');
      } catch (e) {
        messenger.showSnackBar(SnackBar(content: Text('Lỗi xác thực: $e')));
      } finally {
        if (mounted) setState(() => loading = false);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Nhập mã xác thực')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mã xác thực đã gửi đến $email'),
            const SizedBox(height: 12),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Mã xác thực'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: loading ? null : verify,
              child: loading ? const CircularProgressIndicator() : const Text('Xác nhận'),
            )
          ],
        ),
      ),
    );
  }
} 