import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:style_ts/database.dart';
import 'package:style_ts/models.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase store;
  setUp(() async => store = await AppDatabase.open(inMemoryDatabasePath));
  tearDown(() => store.close());

  final photo = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);

  test('register, login, wrong password, duplicate email', () async {
    final user = await store.register('Demo@Test.com', 'secret1');
    expect(user.email, 'demo@test.com');

    final again = await store.login('demo@test.com', 'secret1');
    expect(again.id, user.id);

    expect(
      () => store.login('demo@test.com', 'wrong'),
      throwsA(isA<AuthException>()),
    );
    expect(
      () => store.register('demo@test.com', 'secret1'),
      throwsA(isA<AuthException>()),
    );
    expect(
      () => store.register('not-an-email', 'secret1'),
      throwsA(isA<AuthException>()),
    );
    expect(
      () => store.register('short@test.com', '123'),
      throwsA(isA<AuthException>()),
    );
  });

  test('aesthetic is saved and returned on next login', () async {
    final user = await store.register('a@b.com', 'secret1');
    expect(user.aesthetic, isNull);
    await store.setAesthetic(user.id, 'rock_punk');

    final again = await store.login('a@b.com', 'secret1');
    expect(again.aesthetic, 'rock_punk');
  });

  test('outfits are stored per user and category', () async {
    final user1 = await store.register('one@test.com', 'secret1');
    final user2 = await store.register('two@test.com', 'secret1');

    await store.addOutfit(
      userId: user1.id,
      category: 'y2k',
      title: 'A',
      image: photo,
    );
    await store.addOutfit(
      userId: user1.id,
      category: 'grunge',
      title: '',
      image: photo,
    );

    expect((await store.outfits(user1.id)).length, 2);
    final y2k = await store.outfits(user1.id, category: 'y2k');
    expect(y2k.single.title, 'A');
    expect(y2k.single.image, photo);
    expect((await store.outfits(user2.id)), isEmpty);

    final grunge = await store.outfits(user1.id, category: 'grunge');
    expect(grunge.single.title, 'Untitled fit');

    // Preview queries return thumbnails, while full photos load by ID.
    final previews = await store.outfitPreviews(user1.id, category: 'y2k');
    expect(previews.single.thumbnail, photo);
    expect((await store.outfit(user1.id, y2k.single.id))!.image, photo);
    expect(await store.outfit(user2.id, y2k.single.id), isNull);

    await store.deleteOutfit(user2.id, y2k.single.id);
    expect((await store.outfits(user1.id)).length, 2);
    await store.deleteOutfit(user1.id, y2k.single.id);
    expect((await store.outfits(user1.id)).length, 1);
  });
}
