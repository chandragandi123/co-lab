import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/pixel_block.dart';

/// Repository managing Spark-claimed blocks on the Pixel Wall.
abstract class PixelRepository {
  Stream<List<PixelBlock>> watchBlocks();
  Future<void> claimBlock(PixelBlock block);
  void dispose();
}

/// Live Cloud Firestore implementation using `pixel_blocks` collection.
class FirestorePixelRepository implements PixelRepository {
  FirestorePixelRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _blocks =>
      _firestore.collection('pixel_blocks');

  @override
  Stream<List<PixelBlock>> watchBlocks() {
    return _blocks
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PixelBlock.fromFirestore).toList());
  }

  @override
  Future<void> claimBlock(PixelBlock block) async {
    final existingSnap = await _blocks.get();
    final existing = existingSnap.docs.map(PixelBlock.fromFirestore).toList();
    if (!PixelBlock.canPlace(
      x: block.x,
      y: block.y,
      width: block.width,
      height: block.height,
      existing: existing,
    )) {
      throw StateError('Selected pixel region overlaps an existing block.');
    }
    await _blocks.add(block.toMap(useServerTimestamp: true));
  }

  @override
  void dispose() {}
}

/// Real-time in-memory repository seeded with Spark-earned campus blocks.
class DemoPixelRepository implements PixelRepository {
  DemoPixelRepository() {
    final now = DateTime.now();
    _blocks = [
      PixelBlock(
        id: 'px_1',
        ownerId: 'u_maya',
        ownerName: 'Maya Lin',
        title: 'StudyPulse',
        tagline: 'Live quiet-seat radar across 6 campus libraries',
        url: 'https://studypulse.campus.app',
        category: 'Campus App',
        colorValue: 0xFF4F46E5,
        iconIndex: 0,
        x: 2,
        y: 2,
        width: 5,
        height: 3,
        earnedSparks: 5,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      PixelBlock(
        id: 'px_2',
        ownerId: 'u_devon',
        ownerName: 'Devon Brooks',
        title: 'ForgeAI',
        tagline: 'Instant rubric feedback & lab critique for CS majors',
        url: 'https://forgeai.dev',
        category: 'AI & SaaS',
        colorValue: 0xFF0D9488,
        iconIndex: 1,
        x: 9,
        y: 2,
        width: 6,
        height: 3,
        earnedSparks: 6,
        createdAt: now.subtract(const Duration(days: 1, hours: 8)),
      ),
      PixelBlock(
        id: 'px_3',
        ownerId: 'u_lucas',
        ownerName: 'Lucas Vance',
        title: 'BeanLab Coffee',
        tagline: '20% off espresso shots during finals week with .edu ID',
        url: 'https://beanlab.coffee',
        category: 'Local Sponsor',
        colorValue: 0xFFD97706,
        iconIndex: 2,
        x: 18,
        y: 3,
        width: 4,
        height: 4,
        earnedSparks: 5,
        createdAt: now.subtract(const Duration(hours: 19)),
      ),
      PixelBlock(
        id: 'px_4',
        ownerId: 'u_sana',
        ownerName: 'Sana Kapoor',
        title: 'HackSpring 26',
        tagline: '48-hour build sprint • Open to all freshers & builders',
        url: 'https://hackspring.org',
        category: 'Event',
        colorValue: 0xFFE11D48,
        iconIndex: 3,
        x: 25,
        y: 2,
        width: 6,
        height: 3,
        earnedSparks: 6,
        createdAt: now.subtract(const Duration(hours: 12)),
      ),
      PixelBlock(
        id: 'px_5',
        ownerId: 'u_aarav',
        ownerName: 'Aarav Mehta',
        title: 'GreenLoop',
        tagline: 'Zero-fee dorm furniture & textbook swap marketplace',
        url: 'https://greenloop.edu',
        category: 'Sustainability',
        colorValue: 0xFF059669,
        iconIndex: 4,
        x: 4,
        y: 8,
        width: 4,
        height: 2,
        earnedSparks: 2,
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      PixelBlock(
        id: 'px_6',
        ownerId: 'sponsor_cloud',
        ownerName: 'CloudKit Student',
        title: 'CloudKit SDK',
        tagline: 'Deploy Flutter & Firebase student projects in 60s',
        url: 'https://cloudkit.dev/students',
        category: 'Dev Tools',
        colorValue: 0xFF0284C7,
        iconIndex: 5,
        x: 12,
        y: 9,
        width: 5,
        height: 2,
        earnedSparks: 3,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      PixelBlock(
        id: 'px_7',
        ownerId: 'club_design',
        ownerName: 'Figma Guild',
        title: 'UI Jam Fri 5PM',
        tagline: 'Weekly portfolio critique & prototyping pizza night',
        url: 'https://designguild.club',
        category: 'Campus Club',
        colorValue: 0xFF7C3AED,
        iconIndex: 6,
        x: 22,
        y: 10,
        width: 4,
        height: 3,
        earnedSparks: 4,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
    ];
  }

  late final List<PixelBlock> _blocks;
  final StreamController<List<PixelBlock>> _controller =
      StreamController<List<PixelBlock>>.broadcast();

  @override
  Stream<List<PixelBlock>> watchBlocks() async* {
    yield List<PixelBlock>.unmodifiable(_blocks);
    yield* _controller.stream;
  }

  @override
  Future<void> claimBlock(PixelBlock block) async {
    if (!PixelBlock.canPlace(
      x: block.x,
      y: block.y,
      width: block.width,
      height: block.height,
      existing: _blocks,
    )) {
      throw StateError('Selected pixel region overlaps an existing block.');
    }
    final created = PixelBlock(
      id: 'px_${DateTime.now().microsecondsSinceEpoch}',
      ownerId: block.ownerId,
      ownerName: block.ownerName,
      title: block.title,
      tagline: block.tagline,
      url: block.url,
      category: block.category,
      colorValue: block.colorValue,
      iconIndex: block.iconIndex,
      x: block.x,
      y: block.y,
      width: block.width,
      height: block.height,
      imageUrl: block.imageUrl,
      earnedSparks: block.earnedSparks,
      createdAt: DateTime.now(),
    );
    _blocks.insert(0, created);
    _controller.add(List<PixelBlock>.unmodifiable(_blocks));
  }

  @override
  void dispose() {
    _controller.close();
  }
}
