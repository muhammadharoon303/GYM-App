import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../features/member/my_workouts/models/workout_model.dart';
import 'home_firestore_service.dart';
import 'notification_service.dart';

class LeaderboardEntry {
  final String uid;
  final int rankNumber;
  final String username;
  final String photoUrl;
  final int points;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.uid,
    required this.rankNumber,
    required this.username,
    required this.points,
    this.photoUrl = '',
    this.isCurrentUser = false,
  });

  String get rankLabel {
    final mod100 = rankNumber % 100;
    if (mod100 >= 11 && mod100 <= 13) return '${rankNumber}th';
    switch (rankNumber % 10) {
      case 1:
        return '${rankNumber}st';
      case 2:
        return '${rankNumber}nd';
      case 3:
        return '${rankNumber}rd';
      default:
        return '${rankNumber}th';
    }
  }

  String get pointsLabel => '$points Points';
}

class LeaderboardSnapshot {
  final List<LeaderboardEntry> entries;
  final int currentUserScore;
  final String currentUserRank;

  const LeaderboardSnapshot({
    required this.entries,
    required this.currentUserScore,
    required this.currentUserRank,
  });

  static LeaderboardSnapshot empty() {
    return const LeaderboardSnapshot(
      currentUserScore: 0,
      currentUserRank: '—',
      entries: [],
    );
  }
}

class ChallengeDayItem {
  final int dayNumber;
  final String title;
  final String duration;
  final double defaultProgress;

  const ChallengeDayItem({
    required this.dayNumber,
    required this.title,
    required this.duration,
    this.defaultProgress = 0.0,
  });
}

class ChallengeItem {
  final String id;
  final String title;
  final String cardTitle;
  final String description;
  final String duration;
  final String minutes;
  final String totalPointsText;
  final int pointsPerDay;
  final String imagePath;
  final List<ChallengeDayItem> days;
  final List<WorkoutExercise> exercises;

  const ChallengeItem({
    required this.id,
    required this.title,
    required this.cardTitle,
    required this.description,
    required this.duration,
    required this.minutes,
    required this.totalPointsText,
    required this.pointsPerDay,
    required this.imagePath,
    required this.days,
    required this.exercises,
  });
}

/// Firestore backend service for CommunityScreen & ChallengeDetailScreen:
/// - `leaderboard/{uid}`
/// - `challenges/{challengeId}`
/// - `users/{uid}/challenge_progress/{challengeId}`
class CommunityService {
  CommunityService._();

  static final CommunityService instance = CommunityService._();

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  User? get _currentUser =>
      _isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  static const List<WorkoutExercise> defaultChallengeExercises = [
    WorkoutExercise(
      id: 1,
      stepNumber: 1,
      title: 'Global Squat',
      description: 'Builds leg and core strength with a held weight',
      imagePath: 'assets/images/workouts/squat_challenge.jpg',
      thumbnailPath: 'assets/images/workouts/squat_challenge.jpg',
      textColor: Colors.black,
      subtitleColor: Color(0xFF1A1A1A),
    ),
    WorkoutExercise(
      id: 2,
      stepNumber: 2,
      title: 'Pulse Squat',
      description: 'Keeps tension in quads and glutes for deeper endurance',
      imagePath: 'assets/images/workouts/squat_challenge.jpg',
      thumbnailPath: 'assets/images/workouts/squat_challenge.jpg',
      textColor: Colors.black,
      subtitleColor: Color(0xFF1A1A1A),
    ),
    WorkoutExercise(
      id: 3,
      stepNumber: 3,
      title: 'Jump Squat',
      description: 'Builds explosive lower-body power and stamina',
      imagePath: 'assets/images/workouts/squat_challenge.jpg',
      thumbnailPath: 'assets/images/workouts/squat_challenge.jpg',
      textColor: Colors.black,
      subtitleColor: Color(0xFF1A1A1A),
    ),
  ];

  static final List<ChallengeItem> defaultChallenges = [
    const ChallengeItem(
      id: 'squat_100_a_day',
      title: 'Squat 100 a Day',
      cardTitle: 'Squat 100\na Day',
      description:
          'Take on the Squat 100 challenge and boost your lower body power. '
          'Commit to 100 squats every day for 2 weeks to build strength, '
          'improve endurance, and feel the burn!',
      duration: '2 weeks',
      minutes: '28 Mints',
      totalPointsText: '400 Points',
      pointsPerDay: 40,
      imagePath: 'assets/images/workouts/squat_challenge.jpg',
      days: [
        ChallengeDayItem(
          dayNumber: 1,
          title: 'Day 01',
          duration: '28 Mints',
          defaultProgress: 1.0,
        ),
        ChallengeDayItem(
          dayNumber: 2,
          title: 'Day 02',
          duration: '28 Mints',
          defaultProgress: 1.0,
        ),
        ChallengeDayItem(
          dayNumber: 3,
          title: 'Day 03',
          duration: '28 Mints',
          defaultProgress: 0.06,
        ),
      ],
      exercises: defaultChallengeExercises,
    ),
    const ChallengeItem(
      id: 'core_plank_challenge',
      title: 'Core Power Challenge',
      cardTitle: 'Core Power\nChallenge',
      description:
          'Strengthen your abs, obliques, and lower back with focused daily '
          'core sessions over 2 weeks for better posture and stability.',
      duration: '2 weeks',
      minutes: '25 Mints',
      totalPointsText: '350 Points',
      pointsPerDay: 40,
      imagePath: 'assets/images/workouts/squat_challenge.jpg',
      days: [
        ChallengeDayItem(dayNumber: 1, title: 'Day 01', duration: '25 Mints'),
        ChallengeDayItem(dayNumber: 2, title: 'Day 02', duration: '25 Mints'),
        ChallengeDayItem(dayNumber: 3, title: 'Day 03', duration: '25 Mints'),
      ],
      exercises: defaultChallengeExercises,
    ),
    const ChallengeItem(
      id: 'full_body_burn',
      title: 'Full Body Burn',
      cardTitle: 'Full Body\nBurn',
      description:
          'High-energy daily workouts designed to boost stamina, torch '
          'calories, and keep your streak alive.',
      duration: '2 weeks',
      minutes: '30 Mints',
      totalPointsText: '450 Points',
      pointsPerDay: 40,
      imagePath: 'assets/images/workouts/squat_challenge.jpg',
      days: [
        ChallengeDayItem(dayNumber: 1, title: 'Day 01', duration: '30 Mints'),
        ChallengeDayItem(dayNumber: 2, title: 'Day 02', duration: '30 Mints'),
        ChallengeDayItem(dayNumber: 3, title: 'Day 03', duration: '30 Mints'),
      ],
      exercises: defaultChallengeExercises,
    ),
  ];

  Future<void> ensureCommunitySeeded() async {
    final user = _currentUser;
    if (user == null) return;

    try {
      final lbCol = _db.collection('leaderboard');


      // Keep current user's leaderboard profile synchronized.
      final myLbRef = lbCol.doc(user.uid);
      final profileSnap = await _db.collection('users').doc(user.uid).get();
      final profileData = profileSnap.data() ?? {};

      final rawName = user.displayName?.trim() ?? '';
      final generatedHandle = rawName.isNotEmpty
          ? (rawName.startsWith('@')
                ? rawName
                : '@${rawName.toLowerCase().replaceAll(RegExp(r'\s+'), '')}')
          : '@member';

      final storedName = (profileData['username'] as String?)?.trim() ?? '';
      final handle = storedName.isNotEmpty ? storedName : generatedHandle;

      final storedPhoto =
          (profileData['photoUrl'] as String?)?.trim() ??
          (profileData['photoURL'] as String?)?.trim() ??
          '';

      final photoUrl = storedPhoto.isNotEmpty
          ? storedPhoto
          : (user.photoURL ?? '');

      await myLbRef.set({
        'uid': user.uid,
        'username': handle,
        'photoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final chCol = _db.collection('challenges');
      final chSnap = await chCol.limit(1).get();
      if (chSnap.docs.isEmpty) {
        final batch = _db.batch();
        for (int i = 0; i < defaultChallenges.length; i++) {
          final ch = defaultChallenges[i];
          batch.set(chCol.doc(ch.id), {
            'title': ch.title,
            'cardTitle': ch.cardTitle,
            'description': ch.description,
            'duration': ch.duration,
            'minutes': ch.minutes,
            'totalPointsText': ch.totalPointsText,
            'pointsPerDay': ch.pointsPerDay,
            'imageAsset': ch.imagePath,
            'order': i,
            'days': ch.days
                .map(
                  (d) => {
                    'dayNumber': d.dayNumber,
                    'title': d.title,
                    'duration': d.duration,
                  },
                )
                .toList(),
          });
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  Stream<LeaderboardSnapshot> watchLeaderboard() {
    final user = _currentUser;

    if (user == null) {
      return Stream.value(LeaderboardSnapshot.empty());
    }

    return _db
        .collection('leaderboard')
        .orderBy('points', descending: true)
        .snapshots()
        .map((snap) {
          // Only accept records whose document ID matches a real UID.
          // This also excludes old seed_ demo records.
          final realDocs = snap.docs.where((doc) {
            final data = doc.data();
            final uid = data['uid'];

            return !doc.id.startsWith('seed_') &&
                uid is String &&
                uid.isNotEmpty &&
                uid == doc.id;
          }).toList();

          if (realDocs.isEmpty) {
            return LeaderboardSnapshot.empty();
          }

          final entries = <LeaderboardEntry>[];
          int myScore = 0;
          String myRank = '—';

          for (int i = 0; i < realDocs.length; i++) {
            final doc = realDocs[i];
            final data = doc.data();

            final points = (data['points'] as num?)?.toInt() ?? 0;
            final username = (data['username'] as String?)?.trim();
            final photoUrl =
                (data['photoUrl'] as String?) ??
                (data['photoURL'] as String?) ??
                '';

            final isMe = doc.id == user.uid;

            final entry = LeaderboardEntry(
              uid: doc.id,
              rankNumber: i + 1,
              username: username != null && username.isNotEmpty
                  ? username
                  : '@member',
              points: points,
              photoUrl: photoUrl,
              isCurrentUser: isMe,
            );

            entries.add(entry);

            if (isMe) {
              myScore = points;
              myRank = entry.rankLabel;
            }
          }

          return LeaderboardSnapshot(
            entries: entries,
            currentUserScore: myScore,
            currentUserRank: myRank,
          );
        });
  }
  Stream<List<ChallengeItem>> watchChallenges() {
    if (!_isFirebaseReady || _currentUser == null) {
      return Stream.value(defaultChallenges);
    }

    return _db.collection('challenges').orderBy('order').snapshots().map((
      snap,
    ) {
      if (snap.docs.isEmpty) return defaultChallenges;
      return snap.docs.map((doc) {
        final data = doc.data();
        final rawDays = data['days'] as List<dynamic>?;
        final parsedDays = (rawDays ?? const []).map((raw) {
          final m = Map<String, dynamic>.from(raw as Map);
          return ChallengeDayItem(
            dayNumber: (m['dayNumber'] as num?)?.toInt() ?? 1,
            title: (m['title'] as String?) ?? 'Day 01',
            duration: (m['duration'] as String?) ?? '28 Mints',
          );
        }).toList();

        return ChallengeItem(
          id: doc.id,
          title: (data['title'] as String?) ?? 'Squat 100 a Day',
          cardTitle: (data['cardTitle'] as String?) ?? 'Squat 100\na Day',
          description: (data['description'] as String?) ?? '',
          duration: (data['duration'] as String?) ?? '2 weeks',
          minutes: (data['minutes'] as String?) ?? '28 Mints',
          totalPointsText: (data['totalPointsText'] as String?) ?? '400 Points',
          pointsPerDay: (data['pointsPerDay'] as num?)?.toInt() ?? 40,
          imagePath:
              (data['imageAsset'] as String?) ??
              'assets/images/workouts/squat_challenge.jpg',
          days: parsedDays.isNotEmpty
              ? parsedDays
              : defaultChallenges.first.days,
          exercises: defaultChallengeExercises,
        );
      }).toList();
    });
  }

  /// Streams day progress map (`dayNumber.toString() -> 0.0..1.0`) for a challenge.
  Stream<Map<String, double>> watchChallengeProgress(String challengeId) {
    final user = _currentUser;
    if (user == null || challengeId.isEmpty) {
      return Stream.value(const {'1': 1.0, '2': 1.0, '3': 0.06});
    }

    return _db
        .collection('users')
        .doc(user.uid)
        .collection('challenge_progress')
        .doc(challengeId)
        .snapshots()
        .map((snap) {
          final data = snap.data();
          final raw = data?['dayProgress'] as Map<String, dynamic>?;
          if (raw == null) return const {};
          return raw.map(
            (k, v) => MapEntry(k, (v as num).toDouble().clamp(0.0, 1.0)),
          );
        });
  }

  Future<void> completeChallengeDay({
    required String challengeId,
    required String challengeTitle,
    required int dayNumber,
    int pointsEarned = 40,
  }) async {
    final user = _currentUser;
    if (user == null || challengeId.isEmpty) return;

    final todayKey = HomeFirestoreService.formatDateKey(DateTime.now());
    final userRef = _db.collection('users').doc(user.uid);

    try {
      final userSnap = await userRef.get();
      final currentProgress =
          (userSnap.data()?['progressPercent'] as num?)?.toInt() ?? 45;
      final nextProgress = (currentProgress + 4).clamp(0, 100);
      final rawName =
          (userSnap.data()?['username'] as String?)?.trim() ??
          (user.displayName?.trim().isNotEmpty == true
              ? '@${user.displayName!.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '')}'
              : '@member');

      final storedPhoto =
          (userSnap.data()?['photoUrl'] as String?)?.trim() ??
          (userSnap.data()?['photoURL'] as String?)?.trim() ??
          '';
      final photoUrl = storedPhoto.isNotEmpty
          ? storedPhoto
          : (user.photoURL ?? '');

      final batch = _db.batch();

      batch.set(
        userRef.collection('challenge_progress').doc(challengeId),
        {
          'challengeId': challengeId,
          'dayProgress': {'$dayNumber': 1.0},
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      batch.set(userRef, {
        'uid': user.uid,
        'completedWorkouts': FieldValue.increment(1),
        'calories': FieldValue.increment(180),
        'steps': FieldValue.increment(900),
        'points': FieldValue.increment(pointsEarned),
        'progressPercent': nextProgress,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      batch.set(userRef.collection('daily_stats').doc(todayKey), {
        'date': todayKey,
        'completedWorkouts': FieldValue.increment(1),
        'calories': FieldValue.increment(180),
        'steps': FieldValue.increment(900),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      batch.set(_db.collection('leaderboard').doc(user.uid), {
        'uid': user.uid,
        'username': rawName,
        'photoUrl': photoUrl,
        'points': FieldValue.increment(pointsEarned),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await batch.commit();

      await NotificationService.instance.addNotification(
        prefix: 'Challenge Day Completed!',
        message:
            'You earned $pointsEarned points on $challengeTitle (Day ${dayNumber.toString().padLeft(2, '0')})!',
        type: 'challenge',
      );
    } catch (_) {}
  }
}

