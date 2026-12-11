import 'package:flutter/services.dart';

import 'database.dart';
import 'models.dart';

class SampleWardrobe {
  static const email = 'demo@test.com';
  static const password = 'secret1';

  static const _definitions = [
    (
      'friday_gig',
      'Friday gig fit',
      'Leather jacket, red tee, silver chain and dark denim',
    ),
    (
      'studded_denim',
      'Studded denim',
      'Studded blue denim, black tee and clean sneakers',
    ),
    (
      'band_tee_chains',
      'Band tee + chains',
      'Oversized band tee, cargo trousers and layered chains',
    ),
    (
      'tartan_boots',
      'Tartan & boots',
      'Black knit, red tartan and lace-up boots',
    ),
  ];

  /// Seeds once per database. The marker prevents deleted samples from returning.
  static Future<void> ensureSeeded() async {
    if (await db.samplesSeeded()) return;

    User demo;
    try {
      demo = await db.login(email, password);
    } on AuthException {
      demo = await db.register(email, password);
    }

    final seeds = await Future.wait(
      _definitions.map((definition) async {
        final key = definition.$1;
        final full = await rootBundle.load('assets/samples/$key.jpg');
        final thumbnail = await rootBundle.load(
          'assets/samples/${key}_thumb.jpg',
        );
        return SampleOutfitSeed(
          key: key,
          title: definition.$2,
          notes: definition.$3,
          image: full.buffer.asUint8List(
            full.offsetInBytes,
            full.lengthInBytes,
          ),
          thumbnail: thumbnail.buffer.asUint8List(
            thumbnail.offsetInBytes,
            thumbnail.lengthInBytes,
          ),
        );
      }),
    );
    await db.seedSampleOutfits(demo.id, seeds);
  }
}
