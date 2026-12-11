import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/article_store.dart';
import 'data/library_store.dart';
import 'models/catalog.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final entry in <String, String>{
      'Leonida API': 'licenses/LEONIDA_API_MIT.txt',
      'Vazirmatn': 'assets/fonts/OFL.txt',
      'GTADB / Yanis v16 basemap': 'licenses/ATLAS_MAP_ATTRIBUTION.md',
      'Leonida Players': 'licenses/LEONIDA_PLAYERS_DATA.md',
      'GTA Town public creator feeds': 'licenses/GTA_TOWN_PUBLIC_FEEDS.md',
      'Game media rights and credits': 'licenses/GAME_MEDIA_RIGHTS.md',
      'Open GTA 6 Map': 'licenses/OPEN_GTA_MAP_CC_BY.txt',
      'Map icon glyphs': 'licenses/OPEN_GTA_MAP_ICONS_ISC.txt',
      'GTA6 LIFE cheat list': 'licenses/GTA6_LIFE_CHEATS.md',
      'GTA6 LIFE articles and wiki': 'licenses/GTA6_LIFE_LIBRARY.md',
    }.entries) {
      yield LicenseEntryWithLineBreaks([
        entry.key,
      ], await rootBundle.loadString(entry.value));
    }
  });
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<(Catalog, LibraryStore, ArticleStore)> data = load();
  Future<(Catalog, LibraryStore, ArticleStore)> load() async {
    final base =
        jsonDecode(await rootBundle.loadString('assets/data/guide_core.json'))
            as Map<String, dynamic>;
    final town =
        jsonDecode(await rootBundle.loadString('assets/data/town_catalog.json'))
            as Map<String, dynamic>;
    final game =
        jsonDecode(
              await rootBundle.loadString('assets/data/game_map_catalog.json'),
            )
            as Map<String, dynamic>;
    final cheats =
        jsonDecode(
              await rootBundle.loadString('assets/data/cheats_catalog.json'),
            )
            as Map<String, dynamic>;
    final official =
        jsonDecode(await rootBundle.loadString('assets/official/manifest.json'))
            as Map<String, dynamic>;
    final images = <String, dynamic>{
      for (final id in [
        'vice-city',
        'leonida-keys',
        'port-gellhorn',
        'ambrosia',
        'grassrivers',
        'mount-kalaga',
      ])
        'api:locations:${id == 'mount-kalaga' ? 'mount-kalaga-national-park' : id}':
            official[id],
      for (final id in [
        'cal-hampton',
        'boobie-ike',
        'dre-quan-priest',
        'real-dimez',
        'raul-bautista',
        'brian-heder',
      ])
        'api:characters:$id': official[id],
      for (final id in ['jason-duval', 'lucia-caminos'])
        'api:characters:$id': official['jason-lucia'],
    };
    final catalog = Catalog.combine([
      base,
      town,
      game,
      cheats,
    ], imageOverrides: images);
    final library = LibraryStore(await SharedPreferences.getInstance());
    await library.load();
    final articles = ArticleStore();
    await articles.load();
    return (catalog, library, articles);
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<(Catalog, LibraryStore, ArticleStore)>(
        future: data,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return GuideApp(
              catalog: snapshot.data!.$1,
              library: snapshot.data!.$2,
              articles: snapshot.data!.$3,
            );
          }
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('fa'),
            supportedLocales: const [Locale('fa')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: ThemeData(
              brightness: Brightness.dark,
              fontFamily: 'Vazirmatn',
              scaffoldBackgroundColor: const Color(0xff0c151c),
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xfff3b6c7),
                brightness: Brightness.dark,
              ),
            ),
            home: Scaffold(
              body: Center(
                child: snapshot.hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('بارگذاری اطلاعات انجام نشد'),
                          TextButton(
                            onPressed: () => setState(() {
                              data = load();
                            }),
                            child: const Text('تلاش دوباره'),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(),
              ),
            ),
          );
        },
      );
}

class GuideApp extends StatelessWidget {
  const GuideApp({
    super.key,
    required this.catalog,
    required this.library,
    required this.articles,
  });
  final Catalog catalog;
  final LibraryStore library;
  final ArticleStore articles;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: library,
    builder: (context, _) => MaterialApp(
      title: 'Leonida | راهنمای GTA VI',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: library.dark ? ThemeMode.dark : ThemeMode.light,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: GuideShell(catalog: catalog, library: library, articles: articles),
    ),
  );
  ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xffedb3bc),
          brightness: brightness,
        ).copyWith(
          primary: dark ? const Color(0xfff3b6c7) : const Color(0xff9b3c63),
          surface: dark ? const Color(0xff111b21) : const Color(0xfffaf5f3),
          surfaceContainerLow: dark
              ? const Color(0xff16232b)
              : const Color(0xfff0e8e5),
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Vazirmatn',
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xff0c151c)
          : const Color(0xfff8f4f1),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: dark
            ? const Color(0xff0c151c)
            : const Color(0xfff8f4f1),
        toolbarHeight: 62,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: dark
            ? const Color(0xff0c151c)
            : const Color(0xfff8f4f1),
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 10)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: dark
            ? const Color(0xff0c151c)
            : const Color(0xfff8f4f1),
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide.none,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        isDense: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
