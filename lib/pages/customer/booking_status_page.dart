import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';
import 'customer_shell.dart';
import 'payment_page.dart';

class BookingStatusPage extends StatefulWidget {
  final String bookingId;
  const BookingStatusPage({super.key, required this.bookingId});

  @override
  State<BookingStatusPage> createState() => _BookingStatusPageState();
}

class _BookingStatusPageState extends State<BookingStatusPage> {
  Timer? _timer;
  Duration _sisaWaktu = const Duration(minutes: 30);
  bool _sudahNavigasi = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tickWaktu());
  }

  void _tickWaktu() {
    if (!mounted) return;
    final appState = context.read<AppState>();
    final booking = appState.findBooking(widget.bookingId);
    if (booking?.respondDeadline == null) return;
    final sisa = booking!.respondDeadline!.difference(DateTime.now());
    setState(() => _sisaWaktu = sisa.isNegative ? Duration.zero : sisa);

    // Otomatis batalkan jika batas waktu habis dan masih pending (BIZ-4.1)
    if (sisa.isNegative && booking.status == BookingStatus.pending) {
      appState.respondBooking(widget.bookingId, false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _navigasiSetelahRespons(Booking booking) {
    if (_sudahNavigasi) return;
    _sudahNavigasi = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (booking.status == BookingStatus.accepted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => PaymentPage(bookingId: booking.id)),
        );
      } else if (booking.status == BookingStatus.cancelled) {
        showAppSnackBar(
            context, 'Pesanan dibatalkan karena mitra tidak merespons/menolak.',
            error: true);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const CustomerShell()),
          (route) => false,
        );
      }
    });
  }

  String _formatDurasi(Duration d) {
    final menit = d.inMinutes.toString().padLeft(2, '0');
    final detik = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$menit:$detik';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final booking = appState.findBooking(widget.bookingId);

    if (booking == null) {
      return Scaffold(
          appBar: simpleAppBar('Status Pesanan'),
          body: const Center(child: Text('Pesanan tidak ditemukan.')));
    }

    // Jika status sudah berubah dari pending, navigasi otomatis
    if (booking.status != BookingStatus.pending) {
      _navigasiSetelahRespons(booking);
    }

    final scheme = Theme.of(context).colorScheme;
    final waktuKritis = _sisaWaktu.inMinutes < 5;

    return Scaffold(
      appBar: simpleAppBar('Status Pesanan'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle),
                child: Icon(Icons.hourglass_top_rounded,
                    size: 56, color: scheme.primary),
              ),
              const SizedBox(height: 24),
              const Text('Menunggu Konfirmasi Mitra',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                '${booking.workerName} memiliki waktu maksimal 30 menit untuk merespons pesanan ${booking.id}.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: waktuKritis ? Colors.red : scheme.primary,
                ),
                child: Text(_formatDurasi(_sisaWaktu)),
              ),
              Text(
                waktuKritis
                    ? 'segera habis — pesanan akan dibatalkan otomatis'
                    : 'sisa waktu respons',
                style: TextStyle(
                  fontSize: 11.5,
                  color: waktuKritis ? Colors.red : Colors.grey,
                ),
              ),
              const SizedBox(height: 36),

              // Info alur nyata
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.blue.shade100)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 18, color: Colors.blue.shade700),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Halaman ini memperbarui status secara otomatis dari server. '
                        'Mitra pekerja akan merespons melalui tab "Pesanan Masuk" di aplikasi mereka.',
                        style: TextStyle(
                            fontSize: 12, color: Colors.blue.shade700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Tombol kembali ke beranda (tanpa batalkan pesanan)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                        builder: (_) => const CustomerShell()),
                    (route) => false,
                  ),
                  icon: const Icon(Icons.home_outlined),
                  label: const Text('Kembali ke Beranda'),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                ),
              ),
              const SizedBox(height: 10),

              // Tombol batalkan manual
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final state = context.read<AppState>();
                    final konfirmasi = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Batalkan Pesanan?'),
                        content: const Text(
                            'Pesanan akan dibatalkan sebelum mitra merespons. Tidak ada biaya yang dikenakan.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Tidak')),
                          FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Ya, Batalkan')),
                        ],
                      ),
                    );
                    if (konfirmasi == true && mounted) {
                      state.respondBooking(booking.id, false);
                    }
                  },
                  icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                  label: const Text('Batalkan Pesanan',
                      style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
