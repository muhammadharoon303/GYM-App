import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class AppNotification {
  final String id;
  final String prefix;
  final String message;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.prefix,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });

  String get formattedTime {
    final hour24 = createdAt.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = (hour24 % 12 == 0 ? 12 : hour24 % 12).toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  String get sectionLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDate = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final diffDays = today.difference(itemDate).inDays;

    if (diffDays <= 0) return 'Recent';
    if (diffDays == 1) return 'Yesterday';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${createdAt.day.toString().padLeft(2, '0')} ${months[createdAt.month - 1]}, ${createdAt.year}';
  }
}

/// Cloud Firestore service for user notifications under `users/{uid}/notifications`.
class NotificationFirestoreService {
  NotificationFirestoreService._();

  static final NotificationFirestoreService instance =
      NotificationFirestoreService._();

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  User? get _currentUser =>
      _isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>>? _collectionForCurrentUser() {
    final user = _currentUser;
    if (!_isFirebaseReady || user == null) return null;
    return _db.collection('users').doc(user.uid).collection('notifications');
  }

  /// Ensures the signed-in user has starter notifications in Firestore if none exist yet.
  Future<void> ensureNotificationsInitialized() async {
    final col = _collectionForCurrentUser();
    if (col == null) return;

    final existing = await col.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final now = DateTime.now();
    final batch = _db.batch();

    final starterItems = [
      {
        'prefix': 'Reminder!',
        'message':
            "Don't forget to complete your daily workout and keep your streak alive!",
        'isRead': false,
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(minutes: 15))),
      },
      {
        'prefix': 'New Challenge Unlocked!',
        'message': 'Test your skills and earn rewards today!',
        'isRead': false,
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(hours: 2))),
      },
      {
        'prefix': "You're Making Progress!",
        'message': 'Keep up the great work and reach your next milestone!',
        'isRead': true,
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
      },
    ];

    for (final item in starterItems) {
      batch.set(col.doc(), item);
    }

    await batch.commit();
  }

  Stream<List<AppNotification>> watchNotifications() {
    final col = _collectionForCurrentUser();
    if (col == null) {
      return Stream.value(const []);
    }

    return col
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final ts = data['createdAt'];
        final createdAt = ts is Timestamp ? ts.toDate() : DateTime.now();

        return AppNotification(
          id: doc.id,
          prefix: (data['prefix'] as String?)?.trim().isNotEmpty == true
              ? (data['prefix'] as String).trim()
              : 'Notification',
          message: (data['message'] as String?) ?? '',
          createdAt: createdAt,
          isRead: (data['isRead'] as bool?) ?? false,
        );
      }).toList();
    });
  }

  Future<void> markAsRead(String notificationId) async {
    final col = _collectionForCurrentUser();
    if (col == null) return;
    await col.doc(notificationId).update({'isRead': true});
  }

  Future<void> markAllAsRead() async {
    final col = _collectionForCurrentUser();
    if (col == null) return;

    final unread = await col.where('isRead', isEqualTo: false).get();
    if (unread.docs.isEmpty) return;

    final batch = _db.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> addNotification({
    required String prefix,
    required String message,
  }) async {
    final col = _collectionForCurrentUser();
    if (col == null) return;

    await col.add({
      'prefix': prefix.trim(),
      'message': message.trim(),
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
