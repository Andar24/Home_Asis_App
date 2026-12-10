import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_logo.dart';
import '../widgets/common_widgets.dart';
import 'admin/admin_shell.dart';
import 'auth/forgot_password_page.dart';
import 'auth/register_page.dart';
import 'customer/customer_shell.dart';
import 'worker/worker_shell.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _prosesLogin() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final appState = context.read<AppState>();
    final errorMsg = await appState.loginWithFirebase(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (errorMsg != null) {
      showAppSnackBar(context, errorMsg, error: true);
      return;
    }

    final role = appState.currentRole;
    if (role == null) {
      showAppSnackBar(context, 'Gagal memuat peran akun.', error: true);
      return;
    }

    showAppSnackBar(context, 'Berhasil masuk sebagai ${role.label}!');

    final Widget tujuan = switch (role) {
      UserRole.worker  => const WorkerShell(),
      UserRole.admin   => const AdminShell(),
      UserRole.customer => const CustomerShell(),
    };

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => tujuan),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const headerHeight = 220.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F7),
      body: Stack(
        children: [
          _HeaderLengkung(height: headerHeight, scheme: scheme),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: headerHeight - 40),
                  _KartuFormLogin(
                    formKey: _formKey,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    obscurePassword: _obscurePassword,
                    isLoading: _isLoading,
                    onToggleObscure: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    onLupaSandi: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const ForgotPasswordPage()),
                    ),
                    onMasuk: _prosesLogin,
                    onDaftar: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterPage()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Home_Asis',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 11.5),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _HeaderLengkung extends StatelessWidget {
  final double height;
  final ColorScheme scheme;
  const _HeaderLengkung({required this.height, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _LengkungClipper(),
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primary,
              Color.lerp(scheme.primary, Colors.black, 0.30)!,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              children: [
                const AppLogoMark(size: 80),
                const SizedBox(height: 12),
                Text(
                  'Selamat datang kembali!',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LengkungClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 46);
    path.quadraticBezierTo(
        size.width / 2, size.height, size.width, size.height - 46);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ---------------------------------------------------------------------------

class _KartuFormLogin extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool isLoading;
  final VoidCallback onToggleObscure;
  final VoidCallback onLupaSandi;
  final VoidCallback onMasuk;
  final VoidCallback onDaftar;

  const _KartuFormLogin({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.isLoading,
    required this.onToggleObscure,
    required this.onLupaSandi,
    required this.onMasuk,
    required this.onDaftar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Masuk ke Akun Anda',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Gunakan email dan kata sandi terdaftar',
              style:
                  TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 22),

            // ---- Field Email ----
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'contoh@email.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Email wajib diisi';
                }
                if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$')
                    .hasMatch(v.trim())) {
                  return 'Format email tidak valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ---- Field Password ----
            TextFormField(
              controller: passwordController,
              obscureText: obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => isLoading ? null : onMasuk(),
              decoration: InputDecoration(
                labelText: 'Kata Sandi',
                hintText: 'Masukkan kata sandi',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: onToggleObscure,
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
                return null;
              },
            ),
            const SizedBox(height: 10),

            // ---- Lupa sandi ----
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onLupaSandi,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: const Text('Lupa kata sandi?',
                    style: TextStyle(fontSize: 12.5)),
              ),
            ),
            const SizedBox(height: 14),

            PrimaryButton(
              label: isLoading ? 'Memproses...' : 'Masuk',
              onPressed: isLoading ? null : onMasuk,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Belum punya akun?',
                    style: TextStyle(
                        fontSize: 12.5, color: Colors.grey.shade700)),
                TextButton(
                  onPressed: onDaftar,
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(left: 4)),
                  child: const Text('Daftar',
                      style: TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
