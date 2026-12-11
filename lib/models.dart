import 'dart:typed_data';

class Aesthetic {
  final String id;
  final String name;
  final String vibe;
  final int color;

  const Aesthetic(this.id, this.name, this.vibe, this.color);
}

const aesthetics = <Aesthetic>[
  Aesthetic(
    'grunge',
    'Grunge',
    'Flannel, ripped denim, combat boots',
    0xFF8D7B5A,
  ),
  Aesthetic(
    'indie',
    'Indie',
    'Thrifted layers, cardigans, tote bags',
    0xFFD9A441,
  ),
  Aesthetic(
    'rock_punk',
    'Rock Punk',
    'Leather, studs, band tees, chains',
    0xFFE0383E,
  ),
  Aesthetic(
    'soft_boy',
    'Soft Boy',
    'Pastels, knitwear, pearls, loose fits',
    0xFFB8A1E3,
  ),
  Aesthetic(
    'y2k',
    'Y2K',
    'Baggy jeans, tiny tops, shiny accessories',
    0xFF4FC3F7,
  ),
  Aesthetic(
    'dark_academia',
    'Dark Academia',
    'Tweed, turtlenecks, loafers',
    0xFF7B5E3B,
  ),
  Aesthetic(
    'streetwear',
    'Streetwear',
    'Hoodies, sneakers, cargo pants',
    0xFF66BB6A,
  ),
];

Aesthetic? aestheticById(String? id) {
  for (final aesthetic in aesthetics) {
    if (aesthetic.id == id) return aesthetic;
  }
  return null;
}

class User {
  final int id;
  final String email;
  final String? aesthetic;

  const User(this.id, this.email, this.aesthetic);
}

/// Full outfit, including its original JPEG. Only the viewer requests this.
class Outfit {
  final int id;
  final int userId;
  final String category;
  final String title;
  final String notes;
  final Uint8List image;
  final String createdAt;
  final String? sampleKey;

  const Outfit({
    required this.id,
    required this.userId,
    required this.category,
    required this.title,
    required this.notes,
    required this.image,
    required this.createdAt,
    this.sampleKey,
  });

  bool get isSample => sampleKey != null;
}

/// Lightweight wardrobe item. The original image BLOB is deliberately absent.
class OutfitPreview {
  final int id;
  final int userId;
  final String category;
  final String title;
  final String notes;
  final Uint8List thumbnail;
  final String createdAt;
  final String? sampleKey;

  const OutfitPreview({
    required this.id,
    required this.userId,
    required this.category,
    required this.title,
    required this.notes,
    required this.thumbnail,
    required this.createdAt,
    this.sampleKey,
  });

  bool get isSample => sampleKey != null;
}

class SampleOutfitSeed {
  final String key;
  final String title;
  final String notes;
  final Uint8List image;
  final Uint8List thumbnail;

  const SampleOutfitSeed({
    required this.key,
    required this.title,
    required this.notes,
    required this.image,
    required this.thumbnail,
  });
}

/// A readable error that is safe to show in the authentication UI.
class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}
