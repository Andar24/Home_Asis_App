import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

// Tab Ringkasan Dashboard Admin — ditampilkan sebagai tab pertama di AdminShell.
// Navigasi antar tab ditangani oleh NavigationBar di AdminShell.
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final totalPengguna =
        appState.workers.length + appState.customerAccounts.length;
    final terverifikasi = appState.workers
        .where((w) => w.verificationStatus == VerificationStatus.verified)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            StatCard(
                icon: Icons.group_rounded,
                value: '$totalPengguna',
                label: 'Total Pengguna',
                color: Colors.indigo),
            StatCard(
                icon: Icons.today_rounded,
                value: '${appState.pesananHariIni}',
                label: 'Pesanan Hari Ini',
                color: Colors.teal),
            StatCard(
                icon: Icons.payments_rounded,
                value: formatRupiahRibuan(appState.totalPendapatanBulanIni),
                label: 'Pendapatan Terkumpul',
                color: Colors.green),
            StatCard(
                icon: Icons.verified_user_rounded,
                value: '$terverifikasi/${appState.workers.length}',
                label: 'Mitra Terverifikasi',
                color: Colors.orange),
          ],
        ),
        const SizedBox(height: 8),
        const SectionTitle(title: 'Aktivitas Terbaru'),
        appState.bookings.isEmpty
            ? SoftCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('Belum ada transaksi.',
                        style: TextStyle(
                            fontSize: 12.5, color: Colors.grey.shade500)),
                  ),
                ),
              )
            : SoftCard(
                child: Column(
                  children: appState.bookings.take(5).map((b) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(Icons.circle, size: 8, color: b.status.color),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${b.customerName} memesan ${b.categoryName} dari ${b.workerName}',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          BookingStatusPill(status: b.status),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
      ],
    );
  }
}
