import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:leonida_guide/main.dart';
import 'package:leonida_guide/data/article_store.dart';
import 'package:leonida_guide/data/library_store.dart';
import 'package:leonida_guide/models/catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final width in [360.0, 1280.0]) {
    testWidgets('Persian navigation works at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final store = LibraryStore(await SharedPreferences.getInstance());
      await store.load();
      final base =
          jsonDecode(File('assets/data/guide_core.json').readAsStringSync())
              as Map<String, dynamic>;
      final town =
          jsonDecode(File('assets/data/town_catalog.json').readAsStringSync())
              as Map<String, dynamic>;
      final game =
          jsonDecode(
                File('assets/data/game_map_catalog.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final catalog = Catalog.combine([base, town, game]);
      final articles = ArticleStore();
      await articles.load();
      await tester.pumpWidget(
        GuideApp(catalog: catalog, library: store, articles: articles),
      );
      await tester.pumpAndSettle();
      expect(find.text('به لئونیدا خوش آمدی'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('تنظیمات'));
      await tester.pumpAndSettle();
      expect(find.text('تم تیره'), findsOneWidget);
      await tester.tap(find.text('تم تیره'));
      await tester.pumpAndSettle();
      expect(store.dark, isFalse);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('دانشنامه'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Cal Hampton');
      await tester.pumpAndSettle();
      expect(find.text('Cal Hampton', skipOffstage: true).last, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('نقشه'));
      await tester.pumpAndSettle();
      expect(find.text('نقشهٔ رسمی'), findsOneWidget);
      await tester.tap(find.text('مکان‌های بازی'));
      await tester.pumpAndSettle();
      final count = catalog.entries
          .where((e) => e.onGameMap && e.visibleInGuide && !e.spoiler)
          .length;
      expect(find.text('$count نشان'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('کتابخانه'));
      await tester.pumpAndSettle();
      expect(articles.error, isNull);
      expect(find.textContaining('راهنماها'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
