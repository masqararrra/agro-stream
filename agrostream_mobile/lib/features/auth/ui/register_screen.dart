import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../main.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _isVerifying = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AgroColors.secondary,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.white)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_isVerifying ? 'ПОДТВЕРЖДЕНИЕ' : 'РЕГИСТРАЦИЯ', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 4)),
            Text(_isVerifying ? 'ВВЕДИТЕ КОД ИЗ ПИСЬМА' : 'СТАНЬТЕ ЧАСТЬЮ AGROSTREAM', style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 60),
            if (!_isVerifying) ...[
              _buildField('Ваше имя', _nameController),
              const SizedBox(height: 20),
              _buildField('Email', _emailController),
              const SizedBox(height: 20),
              _buildField('Пароль', _passwordController, isPassword: true),
            ] else ...[
              _buildField('6-значный код', _codeController),
            ],
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AgroColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: _isLoading ? null : (_isVerifying ? _handleVerify : _handleRegister),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(_isVerifying ? 'ПОДТВЕРДИТЬ' : 'СОЗДАТЬ АККАУНТ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withOpacity(0.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Future<void> _handleRegister() async {
    setState(() => _isLoading = true);
    final result = await ref.read(authProvider.notifier).register(
      _emailController.text, 
      _passwordController.text, 
      _nameController.text
    );
    setState(() => _isLoading = false);

    if (result.containsKey('message')) {
      setState(() => _isVerifying = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Код подтверждения отправлен на вашу почту!')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['detail'] ?? 'Ошибка')));
    }
  }

  Future<void> _handleVerify() async {
    setState(() => _isLoading = true);
    final success = await ref.read(authProvider.notifier).verify(_emailController.text, _codeController.text);
    setState(() => _isLoading = false);

    if (success) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Неверный код')));
    }
  }
}
