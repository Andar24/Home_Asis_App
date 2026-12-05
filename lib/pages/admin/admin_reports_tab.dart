import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

// =======================================================================
// HOME_ASIS - Laporan Transaksi (Admin)
// -----------------------------------------------------------------------
// REQ-10.3: "Admin harus dapat melihat laporan transaksi harian,
// mingguan, dan bulanan."
//
// Seluruh data dihitung langsung dari list bookings yang sudah disinkronkan
// real-time dari Cloud Firestore via AppState. Tidak ada array hardcoded.
// Grafik batang dibuat dengan widget dasar (tanpa library chart eksternal).
// =======================================================================
class AdminReportsTab extends StatefulWidget {
  const AdminReportsTab({super.key});

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

enum _Periode { harian, mingguan, bulanan }

class _AdminReportsTabState extends State<AdminReportsTab> {
  _Periode _periode = _Periode.mingguan;

  // ----------------------------------------------------------------
  // Agregasi data booking dari Firestore berdasarkan periode
  // ----------------------------------------------------------------

  /// Hitung jumlah transaksi per hari dalam 7 hari terakhir.
  (List<int>, List<String>) _dataHarian(List<Booking> bookings) {
    final now = DateTime.now();
    final data = <int>[];
    final labels = <String>[];
    const namaHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    for (int i = 6; i >= 0; i--) {
      final hari = now.subtract(Duration(days: i));
      final jumlah = bookings.where((b) {
        return b.createdAt.year == hari.year &&
            b.createdAt.month == hari.month &&
            b.createdAt.day == hari.day;
      }).length;
      data.add(jumlah);
      // weekday: Mon=1 ... Sun=7
      labels.add(namaHari[hari.weekday - 1]);
    }
    return (data, labels);
  }

  /// Hitung jumlah transaksi per minggu dalam 4 minggu terakhir.
  (List<int>, List<String>) _dataMingguan(List<Booking> bookings) {
    final now = DateTime.now();
    final data = <int>[];
    final labels = <String>[];

    for (int mingguKe = 3; mingguKe >= 0; mingguKe--) {
      final mulai = now.subtract(Duration(days: (mingguKe + 1) * 7));
      final selesai = now.subtract(Duration(days: mingguKe * 7));
      final jumlah = bookings.where((b) {
        return b.createdAt.isAfter(mulai) &&
            b.createdAt.isBefore(selesai);
      }).length;
      data.add(jumlah);
      labels.add('M${4 - mingguKe}');
    }
    return (data, labels);
  }

  /// Hitung jumlah transaksi per bulan dalam 6 bulan terakhir.
  (List<int>, List<String>) _dataBulanan(List<Booking> bookings) {
    final now = DateTime.now();
    final data = <int>[];
    final labels = <String>[];
    const namaBulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];

    for (int i = 5; i >= 0; i--) {
      // Hitung bulan mundur
      int bulan = now.month - i;
      int tahun = now.year;
      while (bulan <= 0) {
        bulan += 12;
        tahun -= 1;
      }
      final jumlah = bookings.where((b) {
        return b.createdAt.year == tahun && b.createdAt.month == bulan;
      }).length;
      data.add(jumlah);
      labels.add(namaBulan[bulan - 1]);
    }
    return (data, labels);
  }

  (List<int>, List<String>) _dataAktif(List<Booking> bookings) {
    switch (_periode) {
      case _Periode.harian:
        return _dataHarian(bookings);
      case _Periode.mingguan:
        return _dataMingguan(bookings);
      case _Periode.bulanan:
        return _dataBulanan(bookings);
    }
  }

  // ----------------------------------------------------------------
  // Statistik pendapatan
  // ----------------------------------------------------------------

  int _totalPendapatanPeriode(List<Booking> bookings) {
    final now = DateTime.now();
    return bookings.where((b) {
      if (b.status != BookingStatus.completed) return false;
      switch (_periode) {
        case _Periode.harian:
          return b.createdAt.year == now.year &&
              b.createdAt.month == now.month &&
              b.createdAt.day == now.day;
        case _Periode.mingguan:
          final mulaiMinggu = now.subtract(Duration(days: now.weekday - 1));
          return b.createdAt
              .isAfter(mulaiMinggu.subtract(const Duration(days: 1)));
        case _Periode.bulanan:
          return b.createdAt.year == now.year &&
              b.createdAt.month == now.month;
      }
    }).fold<int>(0, (sum, b) => sum + b.adminFee);
  }

  String get _labelPeriode {
    switch (_periode) {
      case _Periode.harian:
        return 'Hari Ini';
      case _Periode.mingguan:
        return 'Minggu Ini';
      case _Periode.bulanan:
        return 'Bulan Ini';
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final bookings = appState.bookings;
    final (data, labels) = _dataAktif(bookings);

    // Hindari division by zero jika belum ada transaksi sama sekali
    final nilaiMaks =
        data.isEmpty ? 1.0 : data.reduce((a, b) => a > b ? a : b).toDouble();
    final maksimal = nilaiMaks == 0 ? 1.0 : nilaiMaks;

    final scheme = Theme.of(context).colorScheme;
    final completedBookings = bookings
        .where((b) => b.status == BookingStatus.completed)
        .length;
    final pendapatanAdminTotal =
        bookings.where((b) => b.status == BookingStatus.completed).fold<int>(
            0, (sum, b) => sum + b.adminFee);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ---- Kartu statistik ringkasan ----
        Row(
          children: [
            Expanded(
                child: StatCard(
                    icon: Icons.receipt_long_rounded,
                    value: '${bookings.length}',
                    label: 'Total Transaksi',
                    color: Colors.indigo)),
            const SizedBox(width: 12),
            Expanded(
                child: StatCard(
                    icon: Icons.payments_rounded,
                    value: formatRupiahRibuan(pendapatanAdminTotal),
                    label: 'Pendapatan Admin',
                    color: Colors.green)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
                child: StatCard(
                    icon: Icons.check_circle_outline_rounded,
                    value: '$completedBookings',
                    label: 'Pesanan Selesai',
                    color: Colors.teal)),
            const SizedBox(width: 12),
            Expanded(
                child: StatCard(
                    icon: Icons.account_balance_rounded,
                    value: formatRupiahRibuan(
                        _totalPendapatanPeriode(bookings)),
                    label: 'Pendapatan $_labelPeriode',
                    color: Colors.orange)),
          ],
        ),

        const SectionTitle(title: 'Grafik Jumlah Transaksi'),
        SoftCard(
          child: Column(
            children: [
              // ---- Toggle periode ----
              Row(
                children: _Periode.values.map((p) {
                  final aktif = p == _periode;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _periode = p),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: aktif
                              ? scheme.primary
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          p.name[0].toUpperCase() + p.name.substring(1),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: aktif
                                  ? Colors.white
                                  : Colors.grey.shade700),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ---- Bar chart ----
              if (data.every((v) => v == 0))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Belum ada transaksi pada periode ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12.5, color: Colors.grey.shade500),
                  ),
                )
              else
                SizedBox(
                  height: 160,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(data.length, (i) {
                      final tinggi =
                          ((data[i] / maksimal) * 120).clamp(4.0, 120.0);
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              data[i] > 0 ? '${data[i]}' : '',
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 4),
                              height: tinggi,
                              decoration: BoxDecoration(
                                color: data[i] > 0
                                    ? scheme.primary
                                    : Colors.grey.shade200,
                                borderRadius:
                                    const BorderRadius.vertical(
                                        top: Radius.circular(6)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              labels[i],
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
        ),

        const SectionTitle(title: 'Rincian per Kategori'),
        _TabelKategori(bookings: bookings),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tabel ringkasan jumlah & pendapatan per kategori layanan
// ---------------------------------------------------------------------------
class _TabelKategori extends StatelessWidget {
  final List<Booking> bookings;
  const _TabelKategori({required this.bookings});

  @override
  Widget build(BuildContext context) {
    // Hitung completed bookings per kategori
    final Map<String, int> jumlahPerKat = {};
    final Map<String, int> pendapatanPerKat = {};

    for (final b in bookings.where(
        (b) => b.status == BookingStatus.completed)) {
      jumlahPerKat[b.categoryName] =
          (jumlahPerKat[b.categoryName] ?? 0) + 1;
      pendapatanPerKat[b.categoryName] =
          (pendapatanPerKat[b.categoryName] ?? 0) + b.adminFee;
    }

    if (jumlahPerKat.isEmpty) {
      return SoftCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: Text(
              'Belum ada pesanan selesai.',
              style:
                  TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
            ),
          ),
        ),
      );
    }

    final sorted = jumlahPerKat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SoftCard(
      padding: const EdgeInsets.all(0),
      child: Column(
        children: [
          // Header
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14))),
            child: Row(
              children: [
                const Expanded(
                    flex: 3,
                    child: Text('Kategori',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey))),
                const Expanded(
                    child: Text('Pesanan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey))),
                Expanded(
                    child: Text('Pendapatan Admin',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade600))),
              ],
            ),
          ),
          ...sorted.asMap().entries.map((e) {
            final idx = e.key;
            final kat = e.value.key;
            final jml = e.value.value;
            final pend = pendapatanPerKat[kat] ?? 0;
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: Colors
                                  .primaries[idx % Colors.primaries.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Text(kat,
                                style: const TextStyle(fontSize: 12.5),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      )),
                  Expanded(
                      child: Text('$jml',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600))),
                  Expanded(
                      child: Text(formatRupiahRibuan(pend),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.w600))),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
