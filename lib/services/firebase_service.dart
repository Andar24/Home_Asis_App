import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';

typedef UserMap = Map<String, dynamic>;

const List<({String id, String name, IconData icon})> _kInitialCategories = [
  (id: 'listrik',    name: 'Tukang Listrik',            icon: Icons.electrical_services_rounded),
  (id: 'elektronik', name: 'Teknisi Elektronik',         icon: Icons.tv_rounded),
  (id: 'art',        name: 'Pembantu Rumah Tangga',      icon: Icons.emoji_people_rounded),
  (id: 'kebun',      name: 'Tukang Kebun',               icon: Icons.yard_rounded),
  (id: 'cleaning',   name: 'Cleaning Service',           icon: Icons.cleaning_services_rounded),
  (id: 'ledeng',     name: 'Tukang Ledeng',              icon: Icons.plumbing_rounded),
  (id: 'babysitter', name: 'Babysitter',                 icon: Icons.child_care_rounded),
  (id: 'rumah',      name: 'Teknisi Perbaikan Rumah',    icon: Icons.handyman_rounded),
  (id: 'laundry',    name: 'Jasa Cuci & Setrika',        icon: Icons.local_laundry_service_rounded),
];

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> seedInitialData() async {
    final catSnap = await _db.collection('categories').limit(1).get();
    if (catSnap.docs.isEmpty) {
      for (final c in _kInitialCategories) {
        await _db.collection('categories').doc(c.id).set({
          'name': c.name,
          'iconCodePoint': c.icon.codePoint,
          'isActive': true,
        });
      }
    }
  }

  Future<UserMap?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _db.collection('users').doc(user.uid).get();
    return doc.data();
  }

  Future<UserMap?> registerUser({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? categoryId,
    String? categoryName,
    int? pricePerHour,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cred = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final uid = cred.user!.uid;

    final userData = <String, dynamic>{
      'uid': uid,
      'name': name.trim(),
      'email': cleanEmail,
      'username': cleanEmail.split('@').first,
      'role': role.name,
      'isBlocked': false,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await _db.collection('users').doc(uid).set(userData);

    if (role == UserRole.worker && categoryId != null && categoryName != null) {
      final initials = name
          .trim()
          .split(RegExp(r'\s+'))
          .map((e) => e[0])
          .take(2)
          .join()
          .toUpperCase();

      await _db.collection('workers').doc(uid).set({
        'name': name.trim(),
        'email': cleanEmail,
        'username': cleanEmail.split('@').first,
        'initials': initials,
        'avatarColorValue': const Color(0xFF14B8A6).toARGB32(),
        'categoryId': categoryId,
        'categoryName': categoryName,
        'phone': '0812-0000-0000',
        'bio': 'Mitra pekerja baru Home_Asis.',
        'rating': 5.0,
        'reviewCount': 0,
        'distanceKm': 1.5,
        'pricePerHour': pricePerHour ?? 35,
        'verificationStatus': VerificationStatus.unverified.name,
        'isAvailable': true,
        'isBlocked': false,
        'jamMulai': '08.00',
        'jamSelesai': '17.00',
        'jamIstirahatMulai': '12.00',
        'jamIstirahatSelesai': '13.00',
      });
    }

    return userData;
  }

  Future<UserMap?> loginUser(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    final cred = await _auth.signInWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    return doc.data();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Stream<List<ServiceCategory>> streamCategories() {
    return _db.collection('categories').snapshots().map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        final matched = _kInitialCategories.where((c) => c.id == doc.id);
        return ServiceCategory(
          id: doc.id,
          name: d['name'] ?? '',
          icon: matched.isNotEmpty ? matched.first.icon : Icons.handyman_rounded,
          isActive: d['isActive'] ?? true,
        );
      }).toList();
    });
  }

  Stream<List<WorkerProfile>> streamWorkers() {
    return _db.collection('workers').snapshots().map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        return WorkerProfile(
          id: doc.id,
          name: d['name'] ?? '',
          username: d['email'] ?? d['username'] ?? '',
          initials: d['initials'] ?? 'MP',
          avatarColor: Color(d['avatarColorValue'] ?? 0xFF00796B),
          categoryId: d['categoryId'] ?? '',
          categoryName: d['categoryName'] ?? '',
          phone: d['phone'] ?? '',
          bio: d['bio'] ?? '',
          rating: (d['rating'] ?? 5.0).toDouble(),
          reviewCount: d['reviewCount'] ?? 0,
          distanceKm: (d['distanceKm'] ?? 1.0).toDouble(),
          pricePerHour: d['pricePerHour'] ?? 35,
          verificationStatus: VerificationStatus.values.firstWhere(
            (e) => e.name == d['verificationStatus'],
            orElse: () => VerificationStatus.unverified,
          ),
          isAvailable: d['isAvailable'] ?? true,
          isBlocked: d['isBlocked'] ?? false,
          jamMulai: d['jamMulai'] ?? '08.00',
          jamSelesai: d['jamSelesai'] ?? '17.00',
          jamIstirahatMulai: d['jamIstirahatMulai'] ?? '12.00',
          jamIstirahatSelesai: d['jamIstirahatSelesai'] ?? '13.00',
          nik: d['nik'],
          ktpNamaOcr: d['ktpNamaOcr'],
          ocrConfidence: (d['ocrConfidence'] as num?)?.toDouble(),
          ktpImageUrl: d['ktpImageUrl'],
        );
      }).toList();
    });
  }

  Stream<List<Booking>> streamBookings() {
    return _db
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        ReviewItem? review;
        if (d['review'] != null) {
          final r = d['review'] as UserMap;
          review = ReviewItem(
            bookingId: doc.id,
            rating: r['rating'] ?? 5,
            text: r['text'] ?? '',
            createdAt: (r['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            workerReply: r['workerReply'],
          );
        }

        return Booking(
          id: doc.id,
          workerId: d['workerId'] ?? '',
          workerName: d['workerName'] ?? '',
          categoryName: d['categoryName'] ?? '',
          customerId: d['customerId'] ?? '',
          customerName: d['customerName'] ?? '',
          scheduledDate: (d['scheduledDate'] as Timestamp).toDate(),
          scheduledTime: TimeOfDay(
            hour: d['scheduledHour'] ?? 9,
            minute: d['scheduledMinute'] ?? 0,
          ),
          status: BookingStatus.values.firstWhere(
            (e) => e.name == d['status'],
            orElse: () => BookingStatus.pending,
          ),
          serviceFee: d['serviceFee'] ?? 0,
          adminFee: d['adminFee'] ?? 0,
          note: d['note'] ?? '',
          isPaid: d['isPaid'] ?? false,
          paymentMethod: d['paymentMethod'],
          workerClaimedDone: d['workerClaimedDone'] ?? false,
          createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          respondDeadline: (d['respondDeadline'] as Timestamp?)?.toDate(),
          review: review,
        );
      }).toList();
    });
  }

  Future<void> saveBooking(Booking b) async {
    await _db.collection('bookings').doc(b.id).set({
      'workerId': b.workerId,
      'workerName': b.workerName,
      'categoryName': b.categoryName,
      'customerId': b.customerId,
      'customerName': b.customerName,
      'scheduledDate': Timestamp.fromDate(b.scheduledDate),
      'scheduledHour': b.scheduledTime.hour,
      'scheduledMinute': b.scheduledTime.minute,
      'status': b.status.name,
      'serviceFee': b.serviceFee,
      'adminFee': b.adminFee,
      'note': b.note,
      'isPaid': b.isPaid,
      'paymentMethod': b.paymentMethod,
      'workerClaimedDone': b.workerClaimedDone,
      'createdAt': Timestamp.fromDate(b.createdAt),
      'respondDeadline': b.respondDeadline != null
          ? Timestamp.fromDate(b.respondDeadline!)
          : null,
    });
  }

  Future<void> updateBooking(String id, UserMap data) async {
    await _db.collection('bookings').doc(id).update(data);
  }

  Future<void> updateWorker(String id, UserMap data) async {
    await _db.collection('workers').doc(id).update(data);
  }

  Future<void> submitBookingReview({
    required String bookingId,
    required String workerId,
    required int rating,
    required String text,
  }) async {
    final bookingRef = _db.collection('bookings').doc(bookingId);
    final workerRef = _db.collection('workers').doc(workerId);

    await _db.runTransaction((tx) async {
      final workerSnap = await tx.get(workerRef);
      if (workerSnap.exists) {
        final w = workerSnap.data()!;
        final oldRating = (w['rating'] ?? 5.0).toDouble();
        final oldCount = (w['reviewCount'] ?? 0) as int;
        final newCount = oldCount + 1;
        final newRating = ((oldRating * oldCount) + rating) / newCount;

        tx.update(workerRef, {
          'rating': double.parse(newRating.toStringAsFixed(2)),
          'reviewCount': newCount,
        });
      }

      tx.update(bookingRef, {
        'review': {
          'rating': rating,
          'text': text,
          'createdAt': Timestamp.now(),
          'workerReply': null,
        },
      });
    });
  }

  Future<void> addWorkerReply({
    required String bookingId,
    required String replyText,
  }) async {
    await _db.collection('bookings').doc(bookingId).update({
      'review.workerReply': replyText.trim(),
    });
  }

  Stream<List<AppNotification>> streamNotifications() {
    return _db
        .collection('notifications')
        .orderBy('time', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        return AppNotification(
          id: doc.id,
          title: d['title'] ?? '',
          body: d['body'] ?? '',
          time: (d['time'] as Timestamp?)?.toDate() ?? DateTime.now(),
          type: NotificationType.values.firstWhere(
            (e) => e.name == d['type'],
            orElse: () => NotificationType.sistem,
          ),
          targetRole: UserRole.values.firstWhere(
            (e) => e.name == d['targetRole'],
            orElse: () => UserRole.customer,
          ),
          isRead: d['isRead'] ?? false,
        );
      }).toList();
    });
  }

  Future<void> addNotification({
    required String title,
    required String body,
    required NotificationType type,
    required UserRole role,
  }) async {
    await _db.collection('notifications').add({
      'title': title,
      'body': body,
      'time': Timestamp.now(),
      'type': type.name,
      'targetRole': role.name,
      'isRead': false,
    });
  }

  Future<void> markNotificationRead(String id) async {
    await _db.collection('notifications').doc(id).update({'isRead': true});
  }

  Stream<List<CustomerAccount>> streamCustomers() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'customer')
        .snapshots()
        .map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        return CustomerAccount(
          id: doc.id,
          name: d['name'] ?? '',
          username: d['username'] ?? '',
          email: d['email'] ?? '',
          phone: d['phone'] ?? '-',
          isBlocked: d['isBlocked'] ?? false,
        );
      }).toList();
    });
  }

  Future<void> toggleBlockUser(String uid, bool newBlockedStatus) async {
    await _db.collection('users').doc(uid).update({'isBlocked': newBlockedStatus});
  }

  Future<void> addCategory(ServiceCategory category) async {
    await _db.collection('categories').doc(category.id).set({
      'name': category.name,
      'iconCodePoint': category.icon.codePoint,
      'isActive': category.isActive,
    });
  }

  Future<void> updateCategory(String id, UserMap data) async {
    await _db.collection('categories').doc(id).update(data);
  }

  Future<void> deleteCategory(String id) async {
    await _db.collection('categories').doc(id).delete();
  }
}
