import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a claimed rectangular space on the 40x25 Pixel Wall canvas.
///
/// Each grid cell equals 1,000 pixels on a 1,000,000-pixel canvas.
/// Users unlock larger pixel blocks by earning more Sparks on their pitched ideas.
class PixelBlock {
  const PixelBlock({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    required this.tagline,
    required this.url,
    required this.category,
    required this.colorValue,
    required this.iconIndex,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.createdAt,
    this.imageUrl = '',
    this.earnedSparks = 0,
  });

  static const int gridColumns = 40;
  static const int gridRows = 25;
  static const int pixelsPerCell = 1000;
  static const int totalCanvasPixels = gridColumns * gridRows * pixelsPerCell;
  static const int baseCells = 2;
  static const int bonusCellsPerSpark = 3;
  static const int maxCellsCap = 48;

  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String tagline;
  final String url;
  final String category;
  final int colorValue;
  final int iconIndex;
  final int x;
  final int y;
  final int width;
  final int height;
  final String imageUrl;
  final int earnedSparks;
  final DateTime createdAt;

  int get cellCount => width * height;
  int get pixelCount => cellCount * pixelsPerCell;

  /// Maximum grid cells a user can claim in a block based on earned [sparks].
  static int maxCellsForSparks(int sparks) {
    final safeSparks = sparks < 0 ? 0 : sparks;
    return (baseCells + (safeSparks * bonusCellsPerSpark))
        .clamp(baseCells, maxCellsCap);
  }

  /// Maximum pixel count unlocked for [sparks].
  static int maxPixelsForSparks(int sparks) =>
      maxCellsForSparks(sparks) * pixelsPerCell;

  /// Minimum total sparks required to unlock a block of [cells].
  static int sparksRequiredForCells(int cells) {
    if (cells <= baseCells) return 0;
    return ((cells - baseCells) / bonusCellsPerSpark).ceil();
  }

  /// Returns true if this block overlaps [other] on the 2D grid.
  bool overlaps(PixelBlock other) {
    final noOverlap = x + width <= other.x ||
        other.x + other.width <= x ||
        y + height <= other.y ||
        other.y + other.height <= y;
    return !noOverlap;
  }

  /// Checks whether a candidate rectangle fits inside grid bounds without collision.
  static bool canPlace({
    required int x,
    required int y,
    required int width,
    required int height,
    required List<PixelBlock> existing,
  }) {
    if (x < 0 || y < 0 || width <= 0 || height <= 0) return false;
    if (x + width > gridColumns || y + height > gridRows) return false;
    final candidate = PixelBlock(
      id: '',
      ownerId: '',
      ownerName: '',
      title: '',
      tagline: '',
      url: '',
      category: '',
      colorValue: 0,
      iconIndex: 0,
      x: x,
      y: y,
      width: width,
      height: height,
      createdAt: DateTime.now(),
    );
    return !existing.any((block) => block.overlaps(candidate));
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'ownerId': ownerId,
      'ownerName': ownerName,
      'title': title,
      'tagline': tagline,
      'url': url,
      'category': category,
      'colorValue': colorValue,
      'iconIndex': iconIndex,
      'x': x,
      'y': y,
      'width': width,
      'height': height,
      'imageUrl': imageUrl,
      'earnedSparks': earnedSparks,
      'createdAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
    };
  }

  factory PixelBlock.fromMap(Map<String, dynamic> map, {required String id}) {
    final rawCreatedAt = map['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedDate = rawCreatedAt;
    }

    return PixelBlock(
      id: id,
      ownerId: (map['ownerId'] as String?) ?? '',
      ownerName: (map['ownerName'] as String?) ?? 'Builder',
      title: (map['title'] as String?) ?? 'Project',
      tagline: (map['tagline'] as String?) ?? '',
      url: (map['url'] as String?) ?? 'https://colab.campus.edu',
      category: (map['category'] as String?) ?? 'Campus App',
      colorValue: (map['colorValue'] as int?) ?? 0xFF4F46E5,
      iconIndex: (map['iconIndex'] as int?) ?? 0,
      x: (map['x'] as int?) ?? 0,
      y: (map['y'] as int?) ?? 0,
      width: (map['width'] as int?) ?? 2,
      height: (map['height'] as int?) ?? 1,
      imageUrl: (map['imageUrl'] as String?) ?? '',
      earnedSparks: (map['earnedSparks'] as int?) ?? 0,
      createdAt: parsedDate,
    );
  }

  factory PixelBlock.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return PixelBlock.fromMap(doc.data() ?? const {}, id: doc.id);
  }
}
