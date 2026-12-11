import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:leonida_guide/models/catalog.dart';
import 'package:leonida_guide/data/library_store.dart';
import 'package:leonida_guide/ui/shell.dart';

void main() {
  final catalog = Catalog.fromJson(
    jsonDecode(File('assets/data/town_catalog.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  Future<LibraryStore> mount(WidgetTester tester, CatalogEntry entry) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final library = LibraryStore(await SharedPreferences.getInstance());
    await library.load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: EntryDetails(entry: entry, catalog: catalog, library: library),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return library;
  }

  testWidgets('A source spoiler stays hidden until this item is revealed', (
    tester,
  ) async {
    final e = catalog.entries.firstWhere((e) => e.sourceSpoiler);
    await mount(tester, e);
    expect(find.text(e.title), findsNothing);
    await tester.tap(find.text('نمایش همین مورد'));
    await tester.pumpAndSettle();
    expect(find.text(e.title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Comparison preserves unknowns and excludes hidden spoiler candidates',
    (tester) async {
      final e = catalog.entries.firstWhere(
        (e) => e.id == 'town:vehicles:bravado-buffalo-07',
      );
      await mount(tester, e);
      await tester.scrollUntilVisible(
        find.text('مقایسه با مورد دیگر'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('مقایسه با مورد دیگر'));
      await tester.pumpAndSettle();
      expect(find.text('مقایسهٔ اطلاعات منبع'), findsOneWidget);
      final dropdown = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>),
      );
      final ids = dropdown.items!.map((e) => e.value).toSet();
      for (final hidden in catalog.entries.where(
        (r) => r.kind == 'vehicles' && r.spoiler && r.id != e.id,
      )) {
        expect(ids, isNot(contains(hidden.id)));
      }
      expect(find.text('ثبت نشده'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
