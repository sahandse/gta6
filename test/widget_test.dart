import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:leonida_guide/main.dart';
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
          jsonDecode(File('assets/data/catalog.json').readAsStringSync())
              as Map<String, dynamic>;
      final town =
          jsonDecode(File('assets/data/town_catalog.json').readAsStringSync())
              as Map<String, dynamic>;
      final catalog = Catalog.fromJson({
        ...base,
        'records': [...(base['records'] as List), ...(town['records'] as List)],
        'sources': [...(base['sources'] as List), ...(town['sources'] as List)],
      });
      await tester.pumpWidget(GuideApp(catalog: catalog, library: store));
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
      await tester.enterText(find.byType(TextField).first, 'Albany Hotel');
      await tester.pumpAndSettle();
      expect(
        find.text('Albany Hotel', skipOffstage: true).last,
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('نقشه'));
      await tester.pumpAndSettle();
      expect(find.text('3340 نشان'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
