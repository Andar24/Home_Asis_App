import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/firebase_service.dart';

const List<String> _kKataTerlarang = [
  'anjing', 'bangsat', 'goblok', 'bodoh', 'kontol', 'tolol',
];

class AppState extends ChangeNotifier {
  final FirebaseService _firebase = FirebaseService();

  AppState() {
    categories = [];
    workers = [];
    bookings = [];
    notifications = [];
    customerAccounts = [];
    _initFirebaseStreams();
  }

  UserRole? currentRole;
  String currentUserName = 'Pengguna';
  String currentWorkerId = '';
  String? currentUserId;

  bool get isLoggedIn => currentRole != null;

  late List<ServiceCategory> categories;
  late List<WorkerProfile> workers;
  late List<Booking> bookings;
  late List<AppNotification> notifications;
  late List<CustomerAccount> customerAccounts;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  Future<void> _initFirebaseStreams() async {
    try {
      await _firebase.seedInitialData();

      _subscriptions.add(
        _firebase.streamCategories().listen((data) {
          categories = data;
          notifyListeners();
        }),
      );

      _subscriptions.add(
        _firebase.streamWorkers().listen((data) {
          workers = data;
          notifyListeners();
        }),
      );

      _subscriptions.add(
        _firebase.streamBookings().listen((data) {
          bookings = data;
          notifyListeners();
        }),
      );

      _subscriptions.add(
        _firebase.streamNotifications().listen((data) {
          notifications = data;
          notifyListeners();
        }),
      );

      _subscriptions.add(
        _firebase.streamCustomers().listen((data) {
          customerAccounts = data;
          notifyListeners();
        }),
      );
    } catch (e) {
      debugPrint('Firebase stream init error: $e');
    }
  }

  Future<bool> restoreSession() async {
    try {
      final userData = await _firebase.getCurrentUserProfile();
      if (userData == null || userData['isBlocked'] == true) {
        return false;
      }
      final role = UserRole.values.firstWhere(
        (r) => r.name == userData['role'],
        orElse: () => UserRole.customer,
      );
      final uid = userData['uid'] as String?;
      currentUserId = uid;
      login(
        role,
        name: userData['name'] as String?,
        workerId: role == UserRole.worker ? uid : null,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }

  Future<String?> loginWithFirebase(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();

    try {
      final userData = await _firebase.loginUser(cleanEmail, cleanPass);
      if (userData == null) {
        await _firebase.logout();
        return 'Data profil pengguna tidak ditemukan di database.';
      }

      if (userData['isBlocked'] == true) {
        await _firebase.logout();
        return 'Akun Anda sedang diblokir oleh Admin.';
      }

      final role = UserRole.values.firstWhere(
        (r) => r.name == userData['role'],
        orElse: () => UserRole.customer,
      );
      final uid = userData['uid'] as String?;
      currentUserId = uid;

      login(
        role,
        name: userData['name'] as String?,
        workerId: role == UserRole.worker ? uid : null,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email atau password salah.';
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'user-disabled':
          return 'Akun Anda telah dinonaktifkan.';
        default:
          return e.message ?? 'Gagal login ke server.';
      }
    } catch (e) {
      return 'Terjadi kesalahan koneksi saat login: $e';
    }
  }

  Future<String?> registerWithFirebase({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? categoryId,
    int? tarifPerJam,
  }) async {
    try {
      String? categoryName;
      if (role == UserRole.worker && categoryId != null) {
        final kategori = categories.firstWhere(
          (c) => c.id == categoryId,
          orElse: () => categories.first,
        );
        categoryName = kategori.name;
      }

      final userData = await _firebase.registerUser(
        name: name,
        email: email,
        password: password,
        role: role,
        categoryId: categoryId,
        categoryName: categoryName,
        pricePerHour: tarifPerJam,
      );

      final uid = userData?['uid'] as String?;
      currentUserId = uid;

      if (role == UserRole.worker && categoryId != null) {
        registerWorker(
          id: uid,
          name: name,
          email: email,
          categoryId: categoryId,
          tarifPerJam: tarifPerJam ?? 35,
        );
      }

      login(role, name: name, workerId: uid);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Email sudah terdaftar. Gunakan email lain.';
        case 'weak-password':
          return 'Password terlalu lemah (minimal 6 karakter).';
        case 'invalid-email':
          return 'Format email tidak valid.';
        default:
          return e.message ?? 'Registrasi gagal.';
      }
    } catch (e) {
      return 'Gagal mendaftar: $e';
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      await _firebase.resetPassword(email);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return 'Email tidak terdaftar di sistem.';
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'too-many-requests':
          return 'Terlalu banyak permintaan. Coba lagi beberapa menit lagi.';
        default:
          return e.message ?? 'Gagal mengirim email reset.';
      }
    } catch (e) {
      return 'Terjadi kesalahan koneksi: $e';
    }
  }

  void login(UserRole role, {String? name, String? workerId}) {
    currentRole = role;
    currentUserName =
        name?.trim().isNotEmpty == true ? name!.trim() : currentUserName;
    if (role == UserRole.worker) {
      currentWorkerId =
          workerId ?? (workers.isNotEmpty ? workers.first.id : '');
      currentUserName = findWorker(currentWorkerId)?.name ?? currentUserName;
    } else if (role == UserRole.customer) {
      currentUserName =
          currentUserName == 'Pengguna' ? 'Pelanggan' : currentUserName;
    } else {
      currentUserName =
          currentUserName == 'Pengguna' ? 'Admin Home_Asis' : currentUserName;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _firebase.logout();
    } catch (_) {}
    currentRole = null;
    currentUserId = null;
    currentWorkerId = '';
    notifyListeners();
  }

  WorkerProfile registerWorker({
    String? id,
    required String name,
    required String email,
    required String categoryId,
    required int tarifPerJam,
  }) {
    final kategori = categories.firstWhere(
      (c) => c.id == categoryId,
      orElse: () => categories.first,
    );
    final initials = name.trim().isEmpty
        ? 'MP'
        : name
            .trim()
            .split(RegExp(r'\s+'))
            .map((e) => e[0])
            .take(2)
            .join()
            .toUpperCase();
    final worker = WorkerProfile(
      id: id ??
          'W${workers.length + 1}${DateTime.now().millisecondsSinceEpoch % 1000}',
      name: name,
      username: email.split('@').first,
      initials: initials,
      avatarColor: Colors.primaries[workers.length % Colors.primaries.length],
      categoryId: kategori.id,
      categoryName: kategori.name,
      phone: '0812-0000-0000',
      bio: 'Mitra pekerja baru Home_Asis.',
      rating: 5.0,
      reviewCount: 0,
      distanceKm: 1.0,
      pricePerHour: tarifPerJam,
      verificationStatus: VerificationStatus.unverified,
    );
    currentWorkerId = worker.id;
    notifyListeners();
    return worker;
  }

  WorkerProfile? findWorker(String id) {
    try {
      return workers.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  WorkerProfile get currentWorker {
    final found = findWorker(currentWorkerId);
    if (found != null) return found;
    if (workers.isNotEmpty) return workers.first;
    return WorkerProfile(
      id: currentWorkerId,
      name: currentUserName,
      username: '',
      initials: 'MP',
      avatarColor: const Color(0xFF00796B),
      categoryId: '',
      categoryName: '-',
      phone: '-',
      bio: '',
      rating: 5.0,
      reviewCount: 0,
      distanceKm: 1.0,
      pricePerHour: 35,
      verificationStatus: VerificationStatus.unverified,
    );
  }

  List<WorkerProfile> searchableWorkers({String? categoryId, String query = ''}) {
    final q = query.trim().toLowerCase();
    return workers.where((w) {
      final cocokVerifikasi = w.verificationStatus == VerificationStatus.verified &&
          !w.isBlocked &&
          w.isAvailable;
      final cocokKategori = categoryId == null || w.categoryId == categoryId;
      final cocokQuery = q.isEmpty ||
          w.name.toLowerCase().contains(q) ||
          w.categoryName.toLowerCase().contains(q);
      return cocokVerifikasi && cocokKategori && cocokQuery;
    }).toList()
      ..sort((a, b) => b.skorRekomendasi.compareTo(a.skorRekomendasi));
  }

  bool isSlotBentrok(String workerId, DateTime date, TimeOfDay time) {
    return bookings.any((b) =>
        b.workerId == workerId &&
        b.status != BookingStatus.cancelled &&
        b.scheduledDate.year == date.year &&
        b.scheduledDate.month == date.month &&
        b.scheduledDate.day == date.day &&
        b.scheduledTime.hour == time.hour &&
        b.scheduledTime.minute == time.minute);
  }

  Booking createBooking({
    required WorkerProfile worker,
    required DateTime date,
    required TimeOfDay time,
    String note = '',
  }) {
    final adminFee = (worker.pricePerHour * 0.1).round();
    final booking = Booking(
      id: 'HOMS${DateTime.now().millisecondsSinceEpoch}',
      workerId: worker.id,
      workerName: worker.name,
      categoryName: worker.categoryName,
      customerId: currentUserId ?? '',
      customerName: currentUserName,
      scheduledDate: date,
      scheduledTime: time,
      status: BookingStatus.pending,
      serviceFee: worker.pricePerHour,
      adminFee: adminFee,
      note: note,
      createdAt: DateTime.now(),
      respondDeadline: DateTime.now().add(const Duration(minutes: 30)),
    );
    _firebase.saveBooking(booking);

    _tambahNotifikasi(
      title: 'Pesanan Terkirim',
      body: 'Menunggu konfirmasi dari ${worker.name} (maks. 30 menit).',
      type: NotificationType.pesanan,
      role: UserRole.customer,
    );
    _tambahNotifikasi(
      title: 'Pesanan Baru Masuk',
      body: '$currentUserName memesan jasa ${worker.categoryName}. Segera respon!',
      type: NotificationType.pesanan,
      role: UserRole.worker,
    );
    notifyListeners();
    return booking;
  }

  Booking? findBooking(String id) {
    try {
      return bookings.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  void respondBooking(String bookingId, bool accept) {
    final b = findBooking(bookingId);
    if (b == null) return;
    final newStatus = accept ? BookingStatus.accepted : BookingStatus.cancelled;
    b.status = newStatus;
    _firebase.updateBooking(bookingId, {'status': newStatus.name});

    _tambahNotifikasi(
      title: accept ? 'Pesanan Diterima' : 'Pesanan Ditolak',
      body: accept
          ? '${b.workerName} menerima pesanan Anda. Lanjutkan ke pembayaran.'
          : '${b.workerName} tidak dapat memenuhi pesanan Anda.',
      type: NotificationType.pesanan,
      role: UserRole.customer,
    );
    notifyListeners();
  }

  void cancelBooking(String bookingId) {
    final b = findBooking(bookingId);
    if (b == null) return;
    b.status = BookingStatus.cancelled;
    _firebase.updateBooking(bookingId, {'status': BookingStatus.cancelled.name});
    notifyListeners();
  }

  void payBooking(String bookingId, String method) {
    final b = findBooking(bookingId);
    if (b == null) return;
    b.isPaid = true;
    b.paymentMethod = method;
    b.status = BookingStatus.ongoing;

    _firebase.updateBooking(bookingId, {
      'isPaid': true,
      'paymentMethod': method,
      'status': BookingStatus.ongoing.name,
    });

    _tambahNotifikasi(
      title: 'Pembayaran Berhasil',
      body: 'Dana ditahan sistem (escrow) hingga layanan selesai.',
      type: NotificationType.pembayaran,
      role: UserRole.customer,
    );
    _tambahNotifikasi(
      title: 'Pembayaran Diterima',
      body: 'Pelanggan telah membayar pesanan ${b.id}. Silakan mulai bekerja.',
      type: NotificationType.pembayaran,
      role: UserRole.worker,
    );
    notifyListeners();
  }

  void workerClaimDone(String bookingId) {
    final b = findBooking(bookingId);
    if (b == null) return;
    b.workerClaimedDone = true;
    _firebase.updateBooking(bookingId, {'workerClaimedDone': true});

    _tambahNotifikasi(
      title: 'Konfirmasi Layanan Selesai',
      body: '${b.workerName} menandai pekerjaan selesai. Mohon konfirmasi.',
      type: NotificationType.pesanan,
      role: UserRole.customer,
    );
    notifyListeners();
  }

  void confirmBookingComplete(String bookingId) {
    final b = findBooking(bookingId);
    if (b == null) return;
    b.status = BookingStatus.completed;
    _firebase.updateBooking(bookingId, {'status': BookingStatus.completed.name});
    notifyListeners();
  }

  bool mengandungKataTerlarang(String text) {
    final lower = text.toLowerCase();
    return _kKataTerlarang.any((kata) => lower.contains(kata));
  }

  Future<void> submitReview(String bookingId, int rating, String text) async {
    final b = findBooking(bookingId);
    if (b == null || b.review != null) return;
    await _firebase.submitBookingReview(
      bookingId: bookingId,
      workerId: b.workerId,
      rating: rating,
      text: text,
    );
  }

  Future<void> addWorkerReply(String bookingId, String replyText) async {
    await _firebase.addWorkerReply(bookingId: bookingId, replyText: replyText);
  }

  List<Booking> bookingsWithReviewFor(String workerId) => bookings
      .where((b) => b.workerId == workerId && b.review != null)
      .toList();

  void _tambahNotifikasi({
    required String title,
    required String body,
    required NotificationType type,
    required UserRole role,
  }) {
    notifications.insert(
      0,
      AppNotification(
        id: 'N${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        body: body,
        time: DateTime.now(),
        type: type,
        targetRole: role,
      ),
    );
    _firebase.addNotification(
      title: title,
      body: body,
      type: type,
      role: role,
    );
  }

  List<AppNotification> notificationsForCurrentRole() =>
      notifications.where((n) => n.targetRole == currentRole).toList();

  void markNotificationRead(String id) {
    final idx = notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      notifications[idx].isRead = true;
      _firebase.markNotificationRead(id);
      notifyListeners();
    }
  }

  Future<void> submitKtpForVerification(
    String workerId, {
    required String nik,
    required String namaOcr,
    required double confidence,
    String? ktpImageUrl,
  }) async {
    final w = findWorker(workerId);
    if (w != null) {
      w.nik = nik;
      w.ktpNamaOcr = namaOcr;
      w.ocrConfidence = confidence;
      w.ktpImageUrl = ktpImageUrl;
      w.verificationStatus = VerificationStatus.pending;
    }

    await _firebase.updateWorker(workerId, {
      'nik': nik,
      'ktpNamaOcr': namaOcr,
      'ocrConfidence': confidence,
      'ktpImageUrl': ktpImageUrl,
      'verificationStatus': VerificationStatus.pending.name,
    });
    notifyListeners();
  }

  List<WorkerProfile> get verificationQueue => workers
      .where((w) => w.verificationStatus == VerificationStatus.pending)
      .toList();

  void approveVerification(String workerId) {
    final w = findWorker(workerId);
    if (w == null) return;
    w.verificationStatus = VerificationStatus.verified;
    _firebase.updateWorker(workerId, {
      'verificationStatus': VerificationStatus.verified.name,
    });

    _tambahNotifikasi(
      title: 'Verifikasi Disetujui',
      body: 'Akun Anda kini berstatus Terverifikasi. Selamat bergabung!',
      type: NotificationType.sistem,
      role: UserRole.worker,
    );
    notifyListeners();
  }

  void rejectVerification(String workerId) {
    final w = findWorker(workerId);
    if (w == null) return;
    w.verificationStatus = VerificationStatus.rejected;
    _firebase.updateWorker(workerId, {
      'verificationStatus': VerificationStatus.rejected.name,
    });

    _tambahNotifikasi(
      title: 'Verifikasi Ditolak',
      body: 'Dokumen KTP tidak dapat diverifikasi. Silakan unggah ulang.',
      type: NotificationType.sistem,
      role: UserRole.worker,
    );
    notifyListeners();
  }

  void setJamOperasional(
    String workerId, {
    required String mulai,
    required String selesai,
    required String istirahatMulai,
    required String istirahatSelesai,
  }) {
    final w = findWorker(workerId);
    if (w == null) return;
    w.jamMulai = mulai;
    w.jamSelesai = selesai;
    w.jamIstirahatMulai = istirahatMulai;
    w.jamIstirahatSelesai = istirahatSelesai;

    _firebase.updateWorker(workerId, {
      'jamMulai': mulai,
      'jamSelesai': selesai,
      'jamIstirahatMulai': istirahatMulai,
      'jamIstirahatSelesai': istirahatSelesai,
    });
    notifyListeners();
  }

  void setWorkerAvailability(String workerId, bool available) {
    final w = findWorker(workerId);
    if (w == null) return;
    w.isAvailable = available;
    _firebase.updateWorker(workerId, {'isAvailable': available});
    notifyListeners();
  }

  void toggleBlockWorker(String workerId) {
    final w = findWorker(workerId);
    if (w == null) return;
    w.isBlocked = !w.isBlocked;
    _firebase.updateWorker(workerId, {'isBlocked': w.isBlocked});
    _firebase.toggleBlockUser(workerId, w.isBlocked);
    notifyListeners();
  }

  void toggleBlockCustomer(String customerId) {
    final c = customerAccounts.firstWhere((c) => c.id == customerId);
    c.isBlocked = !c.isBlocked;
    _firebase.toggleBlockUser(customerId, c.isBlocked);
    notifyListeners();
  }

  void addCategory(String name, IconData icon) {
    final newCat = ServiceCategory(
      id: 'cat${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      icon: icon,
    );
    categories.add(newCat);
    _firebase.addCategory(newCat);
    notifyListeners();
  }

  void renameCategory(String id, String newName) {
    final c = categories.firstWhere((c) => c.id == id);
    final idx = categories.indexOf(c);
    categories[idx] =
        ServiceCategory(id: c.id, name: newName, icon: c.icon, isActive: c.isActive);
    _firebase.updateCategory(id, {'name': newName});
    notifyListeners();
  }

  void toggleCategoryActive(String id) {
    final c = categories.firstWhere((c) => c.id == id);
    c.isActive = !c.isActive;
    _firebase.updateCategory(id, {'isActive': c.isActive});
    notifyListeners();
  }

  Future<void> deleteCategory(String id) async {
    categories.removeWhere((c) => c.id == id);
    await _firebase.deleteCategory(id);
    notifyListeners();
  }

  int get totalPendapatanBulanIni => bookings
      .where((b) => b.status == BookingStatus.completed)
      .fold<int>(0, (sum, b) => sum + b.totalFee);

  int get pesananHariIni => bookings.where((b) {
        final now = DateTime.now();
        return b.scheduledDate.year == now.year &&
            b.scheduledDate.month == now.month &&
            b.scheduledDate.day == now.day;
      }).length;

  List<Booking> bookingsForWorker(String workerId) =>
      bookings.where((b) => b.workerId == workerId).toList();
}
