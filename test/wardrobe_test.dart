import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:style_ts/database.dart';
import 'package:style_ts/models.dart';
import 'package:style_ts/outfit_view_page.dart';
import 'package:style_ts/sample_data.dart';
import 'package:style_ts/theme.dart';
import 'package:style_ts/wardrobe_screen.dart';

Future<void> settle(WidgetTester tester) async {
  for (var frame = 0; frame < 16; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('sample wardrobe scrolls, opens and deletes an outfit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    late final User user;
    late final int targetOutfitId;
    await tester.runAsync(() async {
      db = await AppDatabase.open(inMemoryDatabasePath, false);
      await SampleWardrobe.ensureSeeded();
      user = await db.login(SampleWardrobe.email, SampleWardrobe.password);
      targetOutfitId = (await db.outfitPreviews(
        user.id,
        category: 'rock_punk',
      )).firstWhere((outfit) => outfit.title == 'Tartan & boots').id;
    });
    addTearDown(db.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(AppColors.brand),
        home: WardrobeScreen(
          user: user,
          onChangeStyle: () {},
          onLogout: () {},
          isDarkMode: true,
          onToggleTheme: () {},
        ),
      ),
    );
    await settle(tester);
    expect(find.text('4 FITS SAVED'), findsOneWidget);
    expect(
      find.text('Sample wardrobe · original offline illustrations'),
      findsOneWidget,
    );

    final scroll = find.byKey(const Key('wardrobe_scroll'));
    await tester.drag(scroll, const Offset(0, -420));
    await settle(tester);
    await tester.drag(scroll, const Offset(0, 420));
    await settle(tester);
    expect(tester.takeException(), isNull);

    final tile = find.byKey(ValueKey(targetOutfitId));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await settle(tester);
    expect(find.byType(OutfitViewPage), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    expect(find.text('Delete this outfit?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);

    expect(find.byType(OutfitViewPage), findsNothing);
    await settle(tester);
    expect(find.text('3 FITS SAVED'), findsOneWidget);
    final remaining = await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
      return db.outfitPreviews(user.id, category: 'rock_punk');
    });
    expect(remaining, hasLength(3));
    expect(tester.takeException(), isNull);
  });
}
