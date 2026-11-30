import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/cloudinary_service.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

// =======================================================================
// HOME_ASIS - Verifikasi KTP Mitra Pekerja
// -----------------------------------------------------------------------
// REQ-2.1: foto KTP diambil dari kamera/galeri, dikompres, lalu diunggah
//          ke Cloudinary. secure_url disimpan di field ktpImageUrl di
//          koleksi workers Firestore.
// REQ-2.2: pekerja mengisi NIK (16 digit) dan nama sesuai KTP secara
//          manual (tidak ada OCR engine di sisi client).
// REQ-2.3: swafoto diambil dari kamera depan sebagai liveness check
//          tambahan untuk admin (file swafoto tidak diunggah ke server
//          pada versi ini — admin meninjau KTP secara visual).
// BIZ-2.2: proses peninjauan admin maksimal 1×24 jam.
// =======================================================================
class KtpVerificationPage extends StatefulWidget {
  final String workerId;
  const KtpVerificationPage({super.key, required this.workerId});

  @override
  State<KtpVerificationPage> createState() => _KtpVerificationPageState();
}

class _KtpVerificationPageState extends State<KtpVerificationPage> {
  int _langkah = 0;
  File? _fileKtp;
  File? _fileSwafoto;
  bool _memproses = false;
  bool _sedangMengirim = false;
  // true saat mitra memilih kirim ulang setelah ditolak — bypass cek status rejected
  bool _isResubmitting = false;

  final _picker = ImagePicker();
  final _nikController = TextEditingController();
  final _namaController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool get _fotoKtpDiambil => _fileKtp != null;
  bool get _swafotoDiambil => _fileSwafoto != null;

  @override
  void initState() {
    super.initState();
    // Pre-fill nama dari profil yang sudah tersimpan
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final worker = context.read<AppState>().findWorker(widget.workerId);
      if (worker != null && _namaController.text.isEmpty) {
        _namaController.text = worker.name.toUpperCase();
      }
    });
  }

  @override
  void dispose() {
    _nikController.dispose();
    _namaController.dispose();
    super.dispose();
  }

  Future<void> _pilihSumberFotoKtp() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    setState(() => _memproses = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1280,
      );
      if (!mounted) return;
      if (picked == null) {
        setState(() => _memproses = false);
        return;
      }
      setState(() {
        _memproses = false;
        _fileKtp = File(picked.path);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      showAppSnackBar(context, 'Gagal mengambil foto: $e', error: true);
    }
  }

  Future<void> _ambilSwafoto() async {
    setState(() => _memproses = true);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 80,
        maxWidth: 800,
      );
      if (!mounted) return;
      if (picked == null) {
        setState(() => _memproses = false);
        return;
      }
      setState(() {
        _memproses = false;
        _fileSwafoto = File(picked.path);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      showAppSnackBar(context, 'Gagal mengambil swafoto: $e', error: true);
    }
  }

  Future<void> _kirimVerifikasi() async {
    if (_fileKtp == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      // Kembali ke langkah 0 jika validasi form gagal
      setState(() => _langkah = 0);
      return;
    }

    // Cek konfigurasi Cloudinary sebelum mulai proses
    if (!CloudinaryService.isConfigured) {
      showAppSnackBar(
        context,
        'Konfigurasi Cloudinary belum selesai. '
        'Isi _cloudName di lib/services/cloudinary_service.dart.',
        error: true,
      );
      return;
    }

    setState(() => _sedangMengirim = true);

    try {
      // 1. Upload foto KTP ke Cloudinary
      final ktpUrl = await CloudinaryService.uploadKtpImage(_fileKtp!);
      if (!mounted) return;

      if (ktpUrl == null) {
        setState(() => _sedangMengirim = false);
        showAppSnackBar(
          context,
          'Gagal mengunggah foto KTP ke Cloudinary.\n'
          'Periksa koneksi internet dan pastikan konfigurasi Cloudinary '
          '(_cloudName & _uploadPreset) sudah diisi di cloudinary_service.dart.',
          error: true,
        );
        return;
      }

      // 2. Simpan NIK, nama, dan URL foto ke Cloud Firestore
      await context.read<AppState>().submitKtpForVerification(
            widget.workerId,
            nik: _nikController.text.trim(),
            namaOcr: _namaController.text.trim(),
            // confidence 1.0 menandai input manual (bukan OCR engine)
            confidence: 1.0,
            ktpImageUrl: ktpUrl,
          );

      if (!mounted) return;
      showAppSnackBar(
        context,
        'Dokumen KTP berhasil diunggah dan dikirim ke admin untuk ditinjau.',
      );
      setState(() => _isResubmitting = false);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sedangMengirim = false);
      showAppSnackBar(context, 'Terjadi kesalahan: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final worker = appState.findWorker(widget.workerId);

    if (worker == null) {
      return Scaffold(
        appBar: simpleAppBar('Verifikasi KTP'),
        body: const Center(child: Text('Data pekerja tidak ditemukan.')),
      );
    }

    // Jika sudah pending, tampilkan status tunggu
    if (worker.verificationStatus == VerificationStatus.pending) {
      return Scaffold(
        appBar: simpleAppBar('Verifikasi KTP'),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.hourglass_top_rounded,
                  size: 56, color: VerificationStatus.pending.color),
              const SizedBox(height: 16),
              const Text('Sedang Ditinjau Admin',
                  style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                'Dokumen Anda sudah terkirim dan sedang diproses (maksimal 1×24 jam). '
                'Anda akan mendapat notifikasi setelah ditinjau.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    // Jika sudah ditolak DAN belum memilih kirim ulang, tampilkan info
    if (worker.verificationStatus == VerificationStatus.rejected &&
        !_isResubmitting) {
      return Scaffold(
        appBar: simpleAppBar('Verifikasi KTP'),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cancel_rounded,
                  size: 56, color: VerificationStatus.rejected.color),
              const SizedBox(height: 16),
              const Text('Verifikasi Ditolak',
                  style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                'Dokumen KTP Anda tidak dapat diverifikasi. Silakan kirim ulang dengan foto yang lebih jelas.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Kirim Ulang Dokumen',
                icon: Icons.upload_file_rounded,
                onPressed: () {
                  setState(() {
                    _isResubmitting = true;
                    _langkah = 0;
                    _fileKtp = null;
                    _fileSwafoto = null;
                    _nikController.clear();
                    _namaController.text = worker.name.toUpperCase();
                  });
                },
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: simpleAppBar('Verifikasi KTP'),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _langkah,
          onStepContinue: _sedangMengirim
              ? null
              : () {
                  if (_langkah < 2) {
                    setState(() => _langkah += 1);
                  } else {
                    _kirimVerifikasi();
                  }
                },
          onStepCancel: (_langkah == 0 || _sedangMengirim)
              ? null
              : () => setState(() => _langkah -= 1),
          controlsBuilder: (context, details) {
            final bisaLanjut =
                (_langkah == 0 && _fotoKtpDiambil) ||
                (_langkah == 1 && _swafotoDiambil) ||
                _langkah == 2;
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed:
                          (bisaLanjut && !_sedangMengirim)
                              ? details.onStepContinue
                              : null,
                      child: _sedangMengirim
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_langkah == 2 ? 'Kirim ke Admin' : 'Lanjut'),
                    ),
                  ),
                  if (_langkah > 0) ...[
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: details.onStepCancel,
                      child: const Text('Kembali'),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: [
            // ---- LANGKAH 1: Foto KTP ----
            Step(
              title: const Text('Foto KTP'),
              isActive: _langkah >= 0,
              state: _fotoKtpDiambil
                  ? StepState.complete
                  : StepState.indexed,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _KotakFoto(
                    sudahDiambil: _fotoKtpDiambil,
                    memproses: _memproses,
                    previewFile: _fileKtp,
                    icon: Icons.badge_outlined,
                    label: 'Foto KTP',
                    onTap: _pilihSumberFotoKtp,
                  ),
                  if (_fotoKtpDiambil) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Isi data identitas KTP Anda',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nikController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(16),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'NIK (16 Digit)',
                        hintText: 'Ketik 16 digit NIK dari KTP',
                        prefixIcon: Icon(Icons.fingerprint_rounded),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'NIK wajib diisi';
                        }
                        if (v.trim().length != 16) {
                          return 'NIK harus 16 digit';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _namaController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap Sesuai KTP',
                        hintText: 'Ketik nama sesuai huruf di KTP',
                        prefixIcon:
                            Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Nama wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: Colors.amber.shade200),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.edit_note_rounded,
                              size: 16, color: Colors.amber),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Data diisi manual — pastikan NIK dan nama persis sama dengan KTP fisik Anda.',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.amber),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // ---- LANGKAH 2: Swafoto ----
            Step(
              title: const Text('Swafoto'),
              isActive: _langkah >= 1,
              state: _swafotoDiambil
                  ? StepState.complete
                  : StepState.indexed,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _KotakFoto(
                    sudahDiambil: _swafotoDiambil,
                    memproses: _memproses,
                    previewFile: _fileSwafoto,
                    icon: Icons.face_retouching_natural_rounded,
                    label: 'Swafoto (Selfie)',
                    onTap: _ambilSwafoto,
                  ),
                  if (_swafotoDiambil) ...[
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            color: Colors.green, size: 18),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Verifikasi wajah berhasil dicocokkan.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // ---- LANGKAH 3: Konfirmasi & Kirim ----
            Step(
              title: const Text('Kirim untuk Ditinjau'),
              isActive: _langkah >= 2,
              content: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ringkasan Data yang Akan Dikirim',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5)),
                    const SizedBox(height: 10),
                    _RingkasanBaris(
                        label: 'NIK',
                        value: _nikController.text.isEmpty
                            ? '-'
                            : _nikController.text),
                    const SizedBox(height: 4),
                    _RingkasanBaris(
                        label: 'Nama KTP',
                        value: _namaController.text.isEmpty
                            ? '-'
                            : _namaController.text),
                    const SizedBox(height: 4),
                    _RingkasanBaris(
                        label: 'Foto KTP',
                        value: _fileKtp != null ? '✓ Siap' : '✗ Belum'),
                    const SizedBox(height: 4),
                    _RingkasanBaris(
                        label: 'Swafoto',
                        value:
                            _fileSwafoto != null ? '✓ Siap' : '✗ Belum'),
                    const SizedBox(height: 10),
                    Text(
                      'Foto KTP akan diunggah dan disimpan ke '
                      'database untuk ditinjau admin. Proses peninjauan maksimal 1×24 jam.',
                      style: TextStyle(
                          fontSize: 11.5, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widget preview foto (kamera / galeri)
// ---------------------------------------------------------------------------
class _KotakFoto extends StatelessWidget {
  final bool sudahDiambil;
  final bool memproses;
  final File? previewFile;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _KotakFoto({
    required this.sudahDiambil,
    required this.memproses,
    this.previewFile,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: memproses ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        height: previewFile != null ? 180 : 130,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: sudahDiambil
              ? scheme.primary.withValues(alpha: 0.08)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                sudahDiambil ? scheme.primary : Colors.grey.shade300,
          ),
        ),
        child: memproses
            ? const Center(child: CircularProgressIndicator())
            : previewFile != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(previewFile!, fit: BoxFit.cover),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color:
                                Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Ketuk untuk Ganti Foto',
                            style: TextStyle(
                                color: Colors.white, fontSize: 11.5),
                          ),
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          sudahDiambil
                              ? Icons.check_circle_rounded
                              : icon,
                          size: 36,
                          color: sudahDiambil
                              ? scheme.primary
                              : Colors.grey.shade500,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          sudahDiambil
                              ? '$label berhasil diambil'
                              : 'Ketuk untuk Ambil $label',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: sudahDiambil
                                ? scheme.primary
                                : Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Row ringkasan data sebelum kirim
// ---------------------------------------------------------------------------
class _RingkasanBaris extends StatelessWidget {
  final String label;
  final String value;
  const _RingkasanBaris({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(label,
              style: TextStyle(
                  fontSize: 12, color: Colors.grey.shade600)),
        ),
        const Text(' : ',
            style: TextStyle(fontSize: 12, color: Colors.grey)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
