import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:style_ts/database.dart';
import 'package:style_ts/sample_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test(
    'offline samples are valid, idempotent and preserve user outfits',
    () async {
      db = await AppDatabase.open(inMemoryDatabasePath);
      addTearDown(db.close);

      await SampleWardrobe.ensureSeeded();
      final demo = await db.login(
        SampleWardrobe.email,
        SampleWardrobe.password,
      );
      expect(demo.aesthetic, 'rock_punk');

      final initial = await db.outfitPreviews(demo.id, category: 'rock_punk');
      expect(initial, hasLength(4));
      expect(initial.every((outfit) => outfit.isSample), isTrue);
      expect(
        initial.every((outfit) => outfit.thumbnail.length < 12000),
        isTrue,
      );

      for (final preview in initial) {
        final full = await db.outfit(demo.id, preview.id);
        expect(full!.image.take(3), [0xFF, 0xD8, 0xFF]);
        expect(full.image.length, greaterThan(preview.thumbnail.length));
      }

      await db.addOutfit(
        userId: demo.id,
        category: 'rock_punk',
        title: 'My own fit',
        image: initial.first.thumbnail,
        thumbnail: initial.first.thumbnail,
      );
      await SampleWardrobe.ensureSeeded();
      await SampleWardrobe.ensureSeeded();

      final after = await db.outfitPreviews(demo.id, category: 'rock_punk');
      expect(after, hasLength(5));
      expect(after.where((outfit) => outfit.isSample), hasLength(4));
      expect(
        after.where((outfit) => outfit.title == 'My own fit'),
        hasLength(1),
      );
    },
  );
}
