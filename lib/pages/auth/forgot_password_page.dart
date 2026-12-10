import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _terkirim = false;
  bool _isLoading = false;
  String? _errorMsg;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _kirimTautan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    final appState = context.read<AppState>();
    final error =
        await appState.sendPasswordReset(_emailController.text.trim());

    if (!mounted) return;
    if (error != null) {
      setState(() {
        _errorMsg = error;
        _isLoading = false;
      });
    } else {
      setState(() {
        _terkirim = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: simpleAppBar('Lupa Kata Sandi'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _terkirim ? _buildSukses(scheme) : _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.lock_reset_rounded, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'Reset Kata Sandi Anda',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Masukkan email yang terdaftar. Firebase akan mengirimkan tautan untuk membuat kata sandi baru.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _isLoading ? null : _kirimTautan(),
            decoration: const InputDecoration(
              labelText: 'Email Terdaftar',
              hintText: 'contoh@email.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
              if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$')
                  .hasMatch(v.trim())) {
                return 'Format email tidak valid';
              }
              return null;
            },
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_errorMsg!,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.red)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: _isLoading ? 'Mengirim...' : 'Kirim Tautan Reset',
            onPressed: _isLoading ? null : _kirimTautan,
          ),
        ],
      ),
    );
  }

  Widget _buildSukses(ColorScheme scheme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.mark_email_read_rounded, size: 72, color: scheme.primary),
        const SizedBox(height: 20),
        const Text(
          'Tautan Terkirim!',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Kami telah mengirimkan tautan reset kata sandi ke '
          '${_emailController.text.trim()}. Silakan periksa kotak masuk email Anda.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 16, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Jika email tidak masuk, periksa folder Spam atau coba '
                  'kirim ulang setelah beberapa menit.',
                  style: TextStyle(
                      fontSize: 11.5, color: Colors.blue.shade700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        PrimaryButton(
            label: 'Kembali ke Login',
            onPressed: () => Navigator.of(context).pop()),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => setState(() {
            _terkirim = false;
            _errorMsg = null;
          }),
          child: const Text('Kirim ulang tautan',
              style: TextStyle(fontSize: 12.5)),
        ),
      ],
    );
  }
}
