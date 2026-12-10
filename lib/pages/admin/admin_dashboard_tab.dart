import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

// =======================================================================
// HOME_ASIS - Tab Ringkasan Dashboard Admin
// -----------------------------------------------------------------------
// Menampilkan statistik real-time dari Cloud Firestore: total pendapatan,
// pesanan hari ini, antrean verifikasi KTP, jumlah mitra & pelanggan,
// serta daftar pesanan terbaru.
// =======================================================================
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    final totalMitra = appState.workers.length;
    final mitraTerverifikasi = appState.workers
        .where((w) => w.verificationStatus == VerificationStatus.verified)
        .length;
    final antreanVerifikasi = appState.verificationQueue.length;
    final totalPelanggan = appState.customerAccounts.length;
    final totalPesanan = appState.bookings.length;
    final pesananAktif = appState.bookings
        .where((b) =>
    b.status == BookingStatus.pending ||
        b.status == BookingStatus.accepted ||
        b.status == BookingStatus.ongoing)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Banner sambutan Admin
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                scheme.primary,
                Color.lerp(scheme.primary, Colors.black, 0.25)!,
              ],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ringkasan Operasional',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pantau transaksi, verifikasi mitra, dan aktivitas Home_Asis secara real-time.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Transaksi Selesai',
                      style: TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                    Text(
                      'Rp ${appState.totalPendapatanBulanIni}.000',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Grid Kartu Statistik Utama
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _StatCard(
              icon: Icons.verified_user_rounded,
              color: const Color(0xFFF9A825),
              title: 'Antrean KTP',
              value: '$antreanVerifikasi',
              subtitle: 'Menunggu tinjauan',
            ),
            _StatCard(
              icon: Icons.engineering_rounded,
              color: const Color(0xFF00796B),
              title: 'Mitra Pekerja',
              value: '$totalMitra',
              subtitle: '$mitraTerverifikasi terverifikasi',
            ),
            _StatCard(
              icon: Icons.people_alt_rounded,
              color: const Color(0xFF1E88E5),
              title: 'Pelanggan',
              value: '$totalPelanggan',
              subtitle: 'Akun terdaftar',
            ),
            _StatCard(
              icon: Icons.receipt_long_rounded,
              color: const Color(0xFF2E7D32),
              title: 'Total Pesanan',
              value: '$totalPesanan',
              subtitle: '$pesananAktif sedang berjalan',
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Daftar Pesanan Terbaru
        const Text(
          'Pesanan Terbaru',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        const SizedBox(height: 10),
        if (appState.bookings.isEmpty)
          const SoftCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Belum ada transaksi pesanan masuk.',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
              ),
            ),
          )
        else
          ...appState.bookings.take(5).map((b) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${b.categoryName} • ${b.workerName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pelanggan: ${b.customerName} • Rp ${b.totalFee}.000',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: b.status.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      b.status.label,
                      style: TextStyle(
                        color: b.status.color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
