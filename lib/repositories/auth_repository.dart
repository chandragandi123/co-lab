import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/student_profile.dart';

/// Abstraction over authentication and campus builder profiles.
abstract class AuthRepository {
  bool get isDemoMode;
  StudentProfile? get currentUser;
  Stream<StudentProfile?> authStateChanges();
  Stream<List<StudentProfile>> watchBuilders();

  Future<StudentProfile> signIn({
    required String email,
    required String password,
  });

  Future<StudentProfile> signUp({
    required String name,
    required String email,
    required String password,
    required String college,
    required String major,
    required String gradYear,
    required List<String> skills,
  });

  Future<StudentProfile> signInAsDemoStudent();
  Future<void> updateProfile(StudentProfile updated);
  Future<void> toggleFollow({
    required String currentUid,
    required String targetUid,
  });
  Future<void> signOut();
  void dispose();
}

/// Live Firebase Authentication + Cloud Firestore `users` repository.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  StudentProfile? _cachedUser;
  Completer<void>? _signUpCompleter;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  bool get isDemoMode => false;

  @override
  StudentProfile? get currentUser => _cachedUser;

  @override
  Stream<StudentProfile?> authStateChanges() {
    return _auth.authStateChanges().asyncExpand((firebaseUser) async* {
      if (firebaseUser == null) {
        _cachedUser = null;
        yield null;
        return;
      }
      if (_signUpCompleter != null) {
        await _signUpCompleter!.future;
      }
      if (_auth.currentUser == null) {
        _cachedUser = null;
        yield null;
        return;
      }
      yield* _users.doc(firebaseUser.uid).snapshots().map((snap) {
        if (!snap.exists) {
          final fallback = StudentProfile(
            uid: firebaseUser.uid,
            name: firebaseUser.displayName ?? 'Campus Builder',
            email: firebaseUser.email ?? '',
            college: 'University',
            major: 'Computer Science',
            gradYear: '27',
            bio: 'Exploring new ideas and teams on CO-LAB.',
            skills: const ['Flutter', 'Product'],
            openToCollab: true,
            accentIndex: firebaseUser.uid.hashCode.abs() % 5,
          );
          _cachedUser = fallback;
          return fallback;
        }
        final profile = StudentProfile.fromFirestore(snap);
        _cachedUser = profile;
        return profile;
      });
    });
  }

  @override
  Stream<List<StudentProfile>> watchBuilders() {
    return _users.orderBy('name').snapshots().map(
          (snap) => snap.docs.map(StudentProfile.fromFirestore).toList(),
        );
  }

  @override
  Future<StudentProfile> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final doc = await _users.doc(cred.user!.uid).get();
    late final StudentProfile profile;
    if (doc.exists) {
      profile = StudentProfile.fromFirestore(doc);
    } else {
      profile = StudentProfile(
        uid: cred.user!.uid,
        name: cred.user!.displayName ?? email.split('@').first,
        email: cred.user!.email ?? email.trim(),
        college: 'University',
        major: 'Computer Science',
        gradYear: '27',
        bio: 'Building on CO-LAB.',
        skills: const ['Flutter', 'Firebase'],
        openToCollab: true,
        accentIndex: cred.user!.uid.hashCode.abs() % 5,
      );
      await _users.doc(profile.uid).set(profile.toMap());
    }
    _cachedUser = profile;
    return profile;
  }

  @override
  Future<StudentProfile> signUp({
    required String name,
    required String email,
    required String password,
    required String college,
    required String major,
    required String gradYear,
    required List<String> skills,
  }) async {
    final completer = Completer<void>();
    _signUpCompleter = completer;
    User? createdUser;

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      createdUser = cred.user;
      await createdUser!.updateDisplayName(name.trim());
      final profile = StudentProfile(
        uid: createdUser.uid,
        name: name.trim(),
        email: email.trim(),
        college: college.trim(),
        major: major.trim(),
        gradYear: gradYear.trim(),
        bio: 'Excited to collaborate on impactful campus projects.',
        skills: skills.isEmpty ? const ['Flutter', 'Product'] : skills,
        openToCollab: true,
        accentIndex: createdUser.uid.hashCode.abs() % 5,
      );
      await _users.doc(profile.uid).set(profile.toMap());
      _cachedUser = profile;
      return profile;
    } catch (_) {
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {
          await _auth.signOut().catchError((_) {});
        }
      }
      rethrow;
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
      if (identical(_signUpCompleter, completer)) {
        _signUpCompleter = null;
      }
    }
  }

  @override
  Future<StudentProfile> signInAsDemoStudent() {
    throw UnsupportedError('Demo quick-login is only available in Demo Mode.');
  }

  @override
  Future<void> updateProfile(StudentProfile updated) async {
    await _users.doc(updated.uid).set(updated.toMap(), SetOptions(merge: true));
    _cachedUser = updated;
  }

  @override
  Future<void> toggleFollow({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) return;
    final currentRef = _users.doc(currentUid);
    final targetRef = _users.doc(targetUid);

    final currentSnap = await currentRef.get();
    if (!currentSnap.exists && _cachedUser != null) {
      await currentRef.set(_cachedUser!.toMap());
    }

    final targetSnap = await targetRef.get();
    if (!targetSnap.exists) return;

    final currentFollowing = List<String>.from(
      currentSnap.data()?['followingIds'] as List? ?? const [],
    );
    final targetFollowers = List<String>.from(
      targetSnap.data()?['followerIds'] as List? ?? const [],
    );
    final isFollowing = targetFollowers.contains(currentUid) ||
        currentFollowing.contains(targetUid);

    final batch = _firestore.batch();
    if (isFollowing) {
      batch.update(currentRef, {
        'followingIds': FieldValue.arrayRemove([targetUid]),
      });
      batch.update(targetRef, {
        'followerIds': FieldValue.arrayRemove([currentUid]),
      });
    } else {
      batch.update(currentRef, {
        'followingIds': FieldValue.arrayUnion([targetUid]),
      });
      batch.update(targetRef, {
        'followerIds': FieldValue.arrayUnion([currentUid]),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> signOut() async {
    _cachedUser = null;
    await _auth.signOut();
  }

  @override
  void dispose() {}
}

/// Real-time in-memory repository used when Firebase config isn't attached yet.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({bool startSignedIn = false}) {
    _builders = List<StudentProfile>.from(_seedBuilders);
    if (startSignedIn) {
      _currentUser = _builders.first;
    }
  }

  static final List<StudentProfile> _seedBuilders = [
    const StudentProfile(
      uid: 'u_aarav',
      name: 'Aarav Mehta',
      email: 'aarav.mehta@campus.edu',
      college: 'State Tech University',
      major: 'Computer Science',
      gradYear: '27',
      bio: 'Flutter & Firebase builder obsessed with developer tools and campus micro-communities.',
      skills: ['Flutter', 'Dart', 'Firebase', 'UI/UX', 'Product'],
      openToCollab: true,
      accentIndex: 0,
      followerIds: ['u_maya', 'u_devon'],
      followingIds: ['u_maya'],
    ),
    const StudentProfile(
      uid: 'u_maya',
      name: 'Maya Lin',
      email: 'maya.lin@campus.edu',
      college: 'State Tech University',
      major: 'HCI & Design',
      gradYear: '26',
      bio: 'Designing human-centered mobile experiences. Looking for mobile & backend partners for spring hackathons.',
      skills: ['UI/UX', 'Figma', 'User Research', 'Motion'],
      openToCollab: true,
      accentIndex: 1,
      followerIds: ['u_aarav', 'u_lucas'],
      followingIds: ['u_aarav'],
    ),
    const StudentProfile(
      uid: 'u_devon',
      name: 'Devon Brooks',
      email: 'devon.brooks@campus.edu',
      college: 'State Tech University',
      major: 'Data Science',
      gradYear: '27',
      bio: 'Applied ML & recommender systems. Built two campus study-group tools last semester.',
      skills: ['Python', 'ML/AI', 'Cloud Firestore', 'FastAPI'],
      openToCollab: true,
      accentIndex: 2,
    ),
    const StudentProfile(
      uid: 'u_sana',
      name: 'Sana Kapoor',
      email: 'sana.kapoor@campus.edu',
      college: 'State Tech University',
      major: 'Electrical & CS',
      gradYear: '28',
      bio: 'Hardware-meets-mobile enthusiast. Exploring IoT sustainability dashboards for dorms.',
      skills: ['IoT', 'Flutter', 'Embedded C', 'Backend'],
      openToCollab: false,
      accentIndex: 3,
    ),
    const StudentProfile(
      uid: 'u_lucas',
      name: 'Lucas Vance',
      email: 'lucas.vance@campus.edu',
      college: 'State Tech University',
      major: 'Business & CS',
      gradYear: '26',
      bio: 'Go-to-market, campus growth, and pitch decks. Love helping technical teams ship to real students.',
      skills: ['Growth', 'Product', 'Pitching', 'Analytics'],
      openToCollab: true,
      accentIndex: 4,
    ),
  ];

  late final List<StudentProfile> _builders;
  StudentProfile? _currentUser;

  final StreamController<StudentProfile?> _authController =
      StreamController<StudentProfile?>.broadcast();
  final StreamController<List<StudentProfile>> _buildersController =
      StreamController<List<StudentProfile>>.broadcast();

  @override
  bool get isDemoMode => true;

  @override
  StudentProfile? get currentUser => _currentUser;

  @override
  Stream<StudentProfile?> authStateChanges() async* {
    yield _currentUser;
    yield* _authController.stream;
  }

  @override
  Stream<List<StudentProfile>> watchBuilders() async* {
    yield List<StudentProfile>.unmodifiable(_builders);
    yield* _buildersController.stream;
  }

  @override
  Future<StudentProfile> signIn({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final existing = _builders.where((b) => b.email.toLowerCase() == normalized);
    final profile = existing.isNotEmpty
        ? existing.first
        : StudentProfile(
            uid: 'u_${normalized.hashCode.abs()}',
            name: _prettyNameFromEmail(normalized),
            email: normalized,
            college: 'State Tech University',
            major: 'Computer Science',
            gradYear: '27',
            bio: 'Student builder exploring ideas on CO-LAB.',
            skills: const ['Flutter', 'Firebase'],
            openToCollab: true,
            accentIndex: normalized.hashCode.abs() % 5,
          );
    if (existing.isEmpty) {
      _builders.insert(0, profile);
      _buildersController.add(List<StudentProfile>.unmodifiable(_builders));
    }
    _currentUser = profile;
    _authController.add(profile);
    return profile;
  }

  @override
  Future<StudentProfile> signUp({
    required String name,
    required String email,
    required String password,
    required String college,
    required String major,
    required String gradYear,
    required List<String> skills,
  }) async {
    final profile = StudentProfile(
      uid: 'u_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim(),
      college: college.trim(),
      major: major.trim(),
      gradYear: gradYear.trim(),
      bio: 'New to CO-LAB — ready to build with fellow students.',
      skills: skills.isEmpty ? const ['Flutter', 'Product'] : skills,
      openToCollab: true,
      accentIndex: name.hashCode.abs() % 5,
    );
    _builders.insert(0, profile);
    _currentUser = profile;
    _buildersController.add(List<StudentProfile>.unmodifiable(_builders));
    _authController.add(profile);
    return profile;
  }

  @override
  Future<StudentProfile> signInAsDemoStudent() async {
    _currentUser = _builders.first;
    _authController.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> updateProfile(StudentProfile updated) async {
    final index = _builders.indexWhere((b) => b.uid == updated.uid);
    if (index >= 0) {
      _builders[index] = updated;
    } else {
      _builders.insert(0, updated);
    }
    if (_currentUser?.uid == updated.uid) {
      _currentUser = updated;
      _authController.add(updated);
    }
    _buildersController.add(List<StudentProfile>.unmodifiable(_builders));
  }

  @override
  Future<void> toggleFollow({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) return;
    final currentIdx = _builders.indexWhere((b) => b.uid == currentUid);
    final targetIdx = _builders.indexWhere((b) => b.uid == targetUid);
    if (currentIdx < 0 || targetIdx < 0) return;

    final current = _builders[currentIdx];
    final target = _builders[targetIdx];
    final isFollowing = target.isFollowedBy(currentUid);

    final nextFollowing = List<String>.from(current.followingIds);
    final nextFollowers = List<String>.from(target.followerIds);
    if (isFollowing) {
      nextFollowing.remove(targetUid);
      nextFollowers.remove(currentUid);
    } else {
      if (!nextFollowing.contains(targetUid)) nextFollowing.add(targetUid);
      if (!nextFollowers.contains(currentUid)) nextFollowers.add(currentUid);
    }

    _builders[currentIdx] = current.copyWith(followingIds: nextFollowing);
    _builders[targetIdx] = target.copyWith(followerIds: nextFollowers);

    if (_currentUser?.uid == currentUid) {
      _currentUser = _builders[currentIdx];
      _authController.add(_currentUser);
    }
    _buildersController.add(List<StudentProfile>.unmodifiable(_builders));
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authController.add(null);
  }

  @override
  void dispose() {
    _authController.close();
    _buildersController.close();
  }

  static String _prettyNameFromEmail(String email) {
    final local = email.split('@').first;
    final parts = local.split(RegExp(r'[._-]+')).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return 'Campus Builder';
    return parts
        .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
        .join(' ');
  }
}
