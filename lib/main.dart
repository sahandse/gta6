import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  late Future<(Catalog, LibraryStore)> data = load();
  Future<(Catalog, LibraryStore)> load() async {
    final base =
        jsonDecode(await rootBundle.loadString('assets/data/catalog.json'))
            as Map<String, dynamic>;
    final town =
        jsonDecode(await rootBundle.loadString('assets/data/town_catalog.json'))
            as Map<String, dynamic>;
    final catalog = Catalog.fromJson({
      ...base,
      'records': [...(base['records'] as List), ...(town['records'] as List)],
      'sources': [...(base['sources'] as List), ...(town['sources'] as List)],
    });
    final library = LibraryStore(await SharedPreferences.getInstance());
    await library.load();
    return (catalog, library);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<(Catalog, LibraryStore)>(
    future: data,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return GuideApp(catalog: snapshot.data!.$1, library: snapshot.data!.$2);
      }
      return MaterialApp(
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
  const GuideApp({super.key, required this.catalog, required this.library});
  final Catalog catalog;
  final LibraryStore library;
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
      home: GuideShell(catalog: catalog, library: library),
    ),
  );
  ThemeData theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Vazirmatn',
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xffde7bb6),
      brightness: brightness,
    ),
    scaffoldBackgroundColor: brightness == Brightness.dark
        ? const Color(0xff101218)
        : const Color(0xfff6f4f7),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
