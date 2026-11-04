import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../admin/admin_shell.dart';
import '../customer/customer_shell.dart';
import '../worker/worker_shell.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiController = TextEditingController();
  final _tarifController = TextEditingController(text: '35');

  UserRole _peran = UserRole.customer;
  String _kategoriId = 'listrik';
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _konfirmasiController.dispose();
    _tarifController.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    final appState = context.read<AppState>();
    final errorMsg = await appState.registerWithFirebase(
      name: _namaController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: _peran,
      categoryId: _peran == UserRole.worker ? _kategoriId : null,
      tarifPerJam: _peran == UserRole.worker
          ? (int.tryParse(_tarifController.text.trim()) ?? 35)
          : null,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (errorMsg != null) {
      showAppSnackBar(context, 'Gagal mendaftar: $errorMsg', error: true);
      return;
    }

    final Widget tujuan;
    if (_peran == UserRole.worker) {
      tujuan = const WorkerShell();
    } else if (_peran == UserRole.customer) {
      tujuan = const CustomerShell();
    } else {
      tujuan = const AdminShell();
    }

    showAppSnackBar(context,
        'Pendaftaran berhasil! Selamat datang, ${_namaController.text.trim()}.');
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => tujuan), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final activeCategories = appState.categories;
    final selectedKategori = activeCategories.any((c) => c.id == _kategoriId)
        ? _kategoriId
        : (activeCategories.isNotEmpty ? activeCategories.first.id : null);

    return Scaffold(
      appBar: simpleAppBar('Buat Akun Baru'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Daftar sebagai apa?',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _KartuPilihanPeran(
                        label: 'Pelanggan',
                        icon: Icons.person_rounded,
                        aktif: _peran == UserRole.customer,
                        onTap: () =>
                            setState(() => _peran = UserRole.customer),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KartuPilihanPeran(
                        label: 'Mitra Pekerja',
                        icon: Icons.handyman_rounded,
                        aktif: _peran == UserRole.worker,
                        onTap: () =>
                            setState(() => _peran = UserRole.worker),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // ---- Nama Lengkap ----
                TextFormField(
                  controller: _namaController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),

                // ---- Email ----
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'contoh@email.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: _validasiEmail,
                ),
                const SizedBox(height: 14),

                // ---- Password ----
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscure1,
                  decoration: InputDecoration(
                    labelText: 'Kata Sandi',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscure1 = !_obscure1),
                      icon: Icon(_obscure1
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                    helperText:
                        'Minimal 8 karakter, kombinasi huruf besar/kecil & angka',
                    helperMaxLines: 2,
                  ),
                  validator: _validasiPassword,
                ),
                const SizedBox(height: 14),

                // ---- Konfirmasi Password ----
                TextFormField(
                  controller: _konfirmasiController,
                  obscureText: _obscure2,
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Kata Sandi',
                    prefixIcon: const Icon(Icons.lock_person_outlined),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscure2 = !_obscure2),
                      icon: Icon(_obscure2
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (v) => v != _passwordController.text
                      ? 'Konfirmasi kata sandi tidak cocok'
                      : null,
                ),

                // ---- Bidang Mitra Pekerja ----
                if (_peran == UserRole.worker) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Kategori Keahlian',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedKategori,
                    items: activeCategories
                        .map((c) => DropdownMenuItem(
                            value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _kategoriId = v ?? _kategoriId),
                    decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.category_outlined)),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _tarifController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Tarif per Jam (ribuan rupiah)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (v) =>
                        (v == null || int.tryParse(v) == null)
                            ? 'Masukkan angka tarif yang valid'
                            : null,
                  ),
                ],

                const SizedBox(height: 26),
                PrimaryButton(
                  label:
                      _isLoading ? 'Mendaftarkan...' : 'Daftar Sekarang',
                  onPressed: _isLoading ? null : _daftar,
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Sudah punya akun? Masuk'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _validasiEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(v.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  String? _validasiPassword(String? v) {
    if (v == null || v.length < 8) return 'Kata sandi minimal 8 karakter';
    final adaBesar = v.contains(RegExp(r'[A-Z]'));
    final adaKecil = v.contains(RegExp(r'[a-z]'));
    final adaAngka = v.contains(RegExp(r'[0-9]'));
    if (!adaBesar || !adaKecil || !adaAngka) {
      return 'Harus ada huruf besar, huruf kecil, dan angka';
    }
    return null;
  }
}

// ---------------------------------------------------------------------------

class _KartuPilihanPeran extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool aktif;
  final VoidCallback onTap;
  const _KartuPilihanPeran(
      {required this.label,
      required this.icon,
      required this.aktif,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color:
              aktif ? scheme.primary.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: aktif ? scheme.primary : Colors.grey.shade300,
              width: aktif ? 1.6 : 1),
        ),
        child: Column(
          children: [
            Icon(icon,
                color:
                    aktif ? scheme.primary : Colors.grey.shade500),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color:
                    aktif ? scheme.primary : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
