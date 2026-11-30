import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

// =======================================================================
// HOME_ASIS - Tab Riwayat (Mitra Pekerja)
// -----------------------------------------------------------------------
// Menampilkan pekerjaan selesai/dibatalkan beserta pendapatan bersih
// setelah dipotong biaya layanan 10% (BR-1).
// REQ-7: Mitra pekerja dapat membalas ulasan dari pelanggan (workerReply).
// =======================================================================
class WorkerHistoryTab extends StatelessWidget {
  const WorkerHistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final workerId = appState.currentWorker.id;
    final riwayat = appState
        .bookingsForWorker(workerId)
        .where((b) =>
            b.status == BookingStatus.completed ||
            b.status == BookingStatus.cancelled)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final totalBersih = riwayat
        .where((b) => b.status == BookingStatus.completed)
        .fold<int>(
            0, (sum, b) => sum + (b.serviceFee - (b.serviceFee * 0.1).round()));

    return Scaffold(
      appBar: AppBar(
          title: const Text('Riwayat Pekerjaan',
              style: TextStyle(fontWeight: FontWeight.bold))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SoftCard(
              child: Row(
                children: [
                  const Icon(Icons.payments_rounded, color: Colors.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total pendapatan bersih',
                            style: TextStyle(
                                fontSize: 11.5, color: Colors.grey.shade600)),
                        Text(formatRupiahRibuan(totalBersih),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                  Text('setelah potongan 10%',
                      textAlign: TextAlign.right,
                      style:
                          TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                ],
              ),
            ),
          ),
          Expanded(
            child: riwayat.isEmpty
                ? const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'Belum ada riwayat',
                    message: 'Pekerjaan yang selesai akan tercatat di sini.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: riwayat.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final b = riwayat[index];
                      final bersih =
                          b.serviceFee - (b.serviceFee * 0.1).round();
                      return SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                    child: Text(b.categoryName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14))),
                                BookingStatusPill(status: b.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('Pelanggan: ${b.customerName}',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade600)),
                            Text(formatTanggalSingkat(b.scheduledDate),
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade500)),
                            if (b.status == BookingStatus.completed) ...[
                              const SizedBox(height: 8),
                              Text(
                                  'Pendapatan bersih: ${formatRupiahRibuan(bersih)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5)),
                            ],
                            // ---- Ulasan dari pelanggan ----
                            if (b.review != null) ...[
                              const SizedBox(height: 8),
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RatingStars(
                                      rating: b.review!.rating.toDouble(),
                                      size: 13),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '"${b.review!.text}"',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                          fontStyle: FontStyle.italic),
                                    ),
                                  ),
                                ],
                              ),
                              // ---- Balasan mitra ----
                              if (b.review!.workerReply != null &&
                                  b.review!.workerReply!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.reply_rounded,
                                          size: 15, color: Colors.grey),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Balasan Anda: ${b.review!.workerReply}',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade700,
                                              fontStyle: FontStyle.italic),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                // Tombol balas ulasan
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () =>
                                        _tampilkanDialogBalas(context, b),
                                    icon: const Icon(Icons.reply_rounded,
                                        size: 16),
                                    label: const Text('Balas Ulasan',
                                        style: TextStyle(fontSize: 12)),
                                    style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4)),
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Dialog untuk mitra membalas ulasan pelanggan (workerReply ke Firestore).
  void _tampilkanDialogBalas(BuildContext context, Booking booking) {
    final replyController = TextEditingController();
    final appState = context.read<AppState>();

    showDialog(
      context: context,
      builder: (ctx) {
        bool mengirim = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Balas Ulasan Pelanggan'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tampilkan ulasan asli sebagai konteks
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '"${booking.review!.text}"',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                        fontStyle: FontStyle.italic),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: replyController,
                  maxLines: 3,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Tulis balasan Anda...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: mengirim ? null : () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: mengirim
                    ? null
                    : () async {
                        final teks = replyController.text.trim();
                        if (teks.isEmpty) return;

                        // Filter kata terlarang
                        if (appState.mengandungKataTerlarang(teks)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Balasan mengandung kata tidak pantas.'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => mengirim = true);
                        try {
                          await appState.addWorkerReply(
                              booking.id, teks);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            showAppSnackBar(
                                context, 'Balasan berhasil dikirim.');
                          }
                        } catch (e) {
                          setDialogState(() => mengirim = false);
                          if (context.mounted) {
                            showAppSnackBar(context,
                                'Gagal mengirim balasan: $e',
                                error: true);
                          }
                        }
                      },
                child: mengirim
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Kirim'),
              ),
            ],
          ),
        );
      },
    );
  }
}
