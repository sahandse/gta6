import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/article_store.dart';
import '../data/library_store.dart';
import '../models/catalog.dart';
import 'atlas_view.dart';
import 'cheat_panel.dart';
import 'entry_artwork.dart';
import 'library_view.dart';

const kinds = <String, String>{
  'all': 'همه',
  'locations': 'مکان‌ها',
  'vehicles': 'خودروها',
  'weapons': 'سلاح‌ها',
  'characters': 'شخصیت‌ها',
  'missions': 'مراحل اصلی',
  'side_missions': 'مراحل فرعی',
  'story_tasks': 'کارهای داستانی',
  'secrets': 'رازها',
  'collectibles': 'کلکسیونی‌ها',
  'activities': 'فعالیت‌ها',
  'radio': 'موسیقی تریلرها',
  'cheats': 'کدهای تقلب',
};
IconData kindIcon(String kind) => switch (kind) {
  'vehicles' => Icons.directions_car_rounded,
  'weapons' => Icons.gps_fixed_rounded,
  'characters' => Icons.people_alt_outlined,
  'missions' || 'side_missions' || 'story_tasks' => Icons.flag_outlined,
  'secrets' => Icons.visibility_outlined,
  'collectibles' => Icons.diamond_outlined,
  'activities' => Icons.sports_esports_outlined,
  'radio' => Icons.music_note_rounded,
  'cheats' => Icons.key_rounded,
  _ => Icons.place_outlined,
};

Future<void> perform(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عملیات انجام نشد؛ دوباره تلاش کنید.')),
      );
    }
  }
}

Future<void> openSource(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return;
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Unavailable');
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('بازکردن لینک ممکن نشد.')));
    }
  }
}

class GuideShell extends StatefulWidget {
  const GuideShell({
    super.key,
    required this.catalog,
    required this.library,
    required this.articles,
  });
  final Catalog catalog;
  final LibraryStore library;
  final ArticleStore articles;
  @override
  State<GuideShell> createState() => _GuideShellState();
}

class _GuideShellState extends State<GuideShell> {
  int page = 0;
  String kind = 'all';
  bool favoritesOnly = false;
  CatalogEntry? focus;
  void browse(String value) => setState(() {
    kind = value;
    favoritesOnly = false;
    page = 2;
  });
  void details(CatalogEntry entry) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => EntryDetails(
      entry: entry,
      catalog: widget.catalog,
      library: widget.library,
      onMap: entry.onGameMap
          ? () {
              Navigator.pop(context);
              setState(() {
                focus = entry;
                page = 1;
              });
            }
          : null,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    final library = widget.library;
    final articles = widget.articles;
    final destinations = [
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'خانه',
      ),
      const NavigationDestination(
        icon: Icon(Icons.map_outlined),
        label: 'نقشه',
      ),
      const NavigationDestination(
        icon: Icon(Icons.grid_view_rounded),
        label: 'دانشنامه',
      ),
      const NavigationDestination(
        icon: Icon(Icons.article_outlined),
        selectedIcon: Icon(Icons.article_rounded),
        label: 'کتابخانه',
      ),
      const NavigationDestination(
        icon: Icon(Icons.bookmark_border_rounded),
        label: 'مجموعهٔ من',
      ),
      const NavigationDestination(
        icon: Icon(Icons.tune_rounded),
        label: 'تنظیمات',
      ),
    ];
    final body = switch (page) {
      0 => HomeView(
        catalog: catalog,
        library: library,
        onBrowse: browse,
        onMap: () => setState(() {
          page = 1;
        }),
      ),
      1 => AtlasView(
        entries: catalog.entries,
        focus: focus,
        onOpen: details,
        revealSpoilers: library.spoilers,
      ),
      2 => CatalogView(
        key: ValueKey('$kind:$favoritesOnly'),
        catalog: catalog,
        library: library,
        initialKind: kind,
        favoritesOnly: favoritesOnly,
        onOpen: details,
      ),
      3 => LibraryView(store: articles, initialSection: 'guides'),
      4 => CollectionView(catalog: catalog, library: library, onOpen: details),
      _ => SettingsView(catalog: catalog, library: library),
    };
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LEONIDA',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
                fontSize: 20,
              ),
            ),
            Text('راهنمای غیررسمی GTA VI', style: TextStyle(fontSize: 11)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'جست‌وجو',
            onPressed: () => browse('all'),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (library.error != null)
            MaterialBanner(
              content: Text(library.error!),
              actions: [
                TextButton(
                  onPressed: () => perform(context, library.load),
                  child: const Text('بررسی دوباره'),
                ),
              ],
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  if (constraints.maxWidth >= 900)
                    NavigationRail(
                      selectedIndex: page,
                      onDestinationSelected: (i) => setState(() {
                        page = i;
                      }),
                      labelType: NavigationRailLabelType.all,
                      destinations: destinations
                          .map(
                            (d) => NavigationRailDestination(
                              icon: d.icon,
                              label: Text(d.label),
                            ),
                          )
                          .toList(),
                    ),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 900
          ? NavigationBar(
              selectedIndex: page,
              destinations: destinations,
              onDestinationSelected: (i) => setState(() {
                page = i;
              }),
            )
          : null,
    );
  }
}

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.catalog,
    required this.library,
    required this.onBrowse,
    required this.onMap,
  });
  final Catalog catalog;
  final LibraryStore library;
  final ValueChanged<String> onBrowse;
  final VoidCallback onMap;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      LayoutBuilder(
        builder: (context, c) => SizedBox(
          height: c.maxWidth > 800 ? 360 : 300,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/official/vice-city.webp',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.25),
                  cacheWidth: 1280,
                  excludeFromSemantics: true,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x0010161c), Color(0xe610161c)],
                    ),
                  ),
                ),
                Positioned(
                  top: 18,
                  left: 18,
                  child: const Text(
                    'LEONIDA / FIELD GUIDE',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      letterSpacing: 2,
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  ),
                ),
                Positioned(
                  right: 22,
                  left: 22,
                  bottom: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'به لئونیدا خوش آمدی',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'کشف کن، پیدا کن، علامت بزن.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: onMap,
                        icon: const Icon(Icons.north_east_rounded, size: 18),
                        label: const Text('کاوش در نقشه'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Text(
            'کاوش',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const Spacer(),
          Text(
            '${catalog.visibleEntries.length} رکورد · ${catalog.sources.length} منبع',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, c) => GridView.count(
          crossAxisCount: c.maxWidth > 1000
              ? 4
              : c.maxWidth > 650
              ? 3
              : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent:
              146 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
          children: kinds.entries.where((e) => e.key != 'all').map((e) {
            final count = catalog.visibleEntries
                .where((r) => r.kind == e.key && !r.speculative)
                .length;
            return Semantics(
              button: true,
              label: e.value,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onBrowse(e.key),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CategoryArtwork(
                        kind: e.key,
                        entries: catalog.visibleEntries,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x1010161c), Color(0xef10161c)],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Icon(
                          kindIcon(e.key),
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              e.value,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$count مورد',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'نقشهٔ رسمی و مکان‌های منبع جدا هستند. تصویر ناموجود با عکس ساختگی جایگزین نمی‌شود.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 10),
      Text(
        'پیشرفت روی همین دستگاه ذخیره می‌شود؛ از تنظیمات پشتیبان بگیر.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

class CatalogView extends StatefulWidget {
  const CatalogView({
    super.key,
    required this.catalog,
    required this.library,
    required this.initialKind,
    required this.onOpen,
    this.favoritesOnly = false,
  });
  final Catalog catalog;
  final LibraryStore library;
  final String initialKind;
  final bool favoritesOnly;
  final ValueChanged<CatalogEntry> onOpen;
  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  late String selected = widget.initialKind;
  String query = '', source = 'all', category = 'all';
  bool namedOnly = false;
  @override
  Widget build(BuildContext context) {
    final categories =
        widget.catalog.visibleEntries
            .where((e) => selected == 'all' || e.kind == selected)
            .map((e) => e.category)
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final entries = widget.catalog.visibleEntries
        .where(
          (e) =>
              (selected == 'all' || e.kind == selected) &&
              (source == 'all' || e.sourceId == source) &&
              (category == 'all' || e.category == category) &&
              (!namedOnly || e.name != null) &&
              !e.speculative &&
              (!widget.favoritesOnly ||
                  widget.library.favorites.contains(e.id)) &&
              e.matches(query),
        )
        .toList();
    entries.sort((a, b) {
      if (selected == 'missions') {
        final ao = a.details['order'] as num?, bo = b.details['order'] as num?;
        if (ao != null && bo != null) return ao.compareTo(bo);
      }
      final known = (b.name != null ? 1 : 0) - (a.name != null ? 1 : 0);
      return known != 0 ? known : a.title.compareTo(b.title);
    });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: TextField(
            onChanged: (q) => setState(() {
              query = q;
            }),
            decoration: const InputDecoration(
              hintText: 'جست‌وجوی نام، دسته یا منطقه…',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SizedBox(
          height: 58,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: kinds.entries
                .map(
                  (e) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: selected == e.key,
                      onSelected: (_) => setState(() {
                        selected = e.key;
                        category = 'all';
                      }),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              'فیلترها · ${entries.length} مورد',
              style: const TextStyle(fontSize: 12),
            ),
            children: [
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: source,
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('همهٔ منابع'),
                        ),
                        ...widget.catalog.sources.map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.id, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (s) => setState(() {
                        source = s!;
                      }),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: category,
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('همهٔ دسته‌ها'),
                        ),
                        ...categories.map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (s) => setState(() {
                        category = s!;
                      }),
                    ),
                  ),
                  FilterChip(
                    label: const Text('فقط نام‌های مشخص'),
                    selected: namedOnly,
                    onSelected: (v) => setState(() {
                      namedOnly = v;
                    }),
                  ),
                  Text(
                    '${entries.length} مورد',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? const EmptyView(
                  text:
                      'داده‌ای برای این انتخاب موجود نیست.\nعبارت جست‌وجو یا فیلترها را تغییر بده.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: entries.length,
                  itemBuilder: (context, i) => EntryTile(
                    entry: entries[i],
                    library: widget.library,
                    onTap: () => widget.onOpen(entries[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.library,
    required this.onTap,
  });
  final CatalogEntry entry;
  final LibraryStore library;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final hidden = entry.spoiler && !library.spoilers;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              SizedBox(
                width: 108,
                height: 108,
                child: EntryArtwork(entry: entry, hidden: hidden),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 0, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hidden ? 'محتوای دارای اسپویل' : entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        entry.status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        hidden ? 'برای نمایش لمس کن' : entry.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'علاقه‌مندی',
                onPressed: () => perform(
                  context,
                  () => library.toggle('favorites', entry.id),
                ),
                iconSize: 20,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  library.favorites.contains(entry.id)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.travel_explore_rounded,
            size: 52,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class EntryDetails extends StatefulWidget {
  const EntryDetails({
    super.key,
    required this.entry,
    required this.catalog,
    required this.library,
    this.onMap,
  });
  final CatalogEntry entry;
  final Catalog catalog;
  final LibraryStore library;
  final VoidCallback? onMap;
  @override
  State<EntryDetails> createState() => _EntryDetailsState();
}

class _EntryDetailsState extends State<EntryDetails> {
  late final note = TextEditingController(
    text: widget.library.note(widget.entry.id),
  );
  bool revealed = false;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.library,
    builder: (context, _) {
      final e = widget.entry,
          l = widget.library,
          s = widget.catalog.sources.firstWhere((s) => s.id == e.sourceId);
      return FractionallySizedBox(
        heightFactor: 0.9,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  Expanded(child: Text(kinds[e.kind] ?? e.kind)),
                  IconButton(
                    tooltip: 'بستن',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(
                height: 190,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: EntryArtwork(
                    entry: e,
                    hidden: e.spoiler && !l.spoilers && !revealed,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (e.spoiler && !l.spoilers && !revealed) ...[
                const EmptyView(
                  text: 'این مورد ممکن است داستان یا محل رازها را آشکار کند.',
                ),
                FilledButton(
                  onPressed: () => setState(() {
                    revealed = true;
                  }),
                  child: const Text('نمایش همین مورد'),
                ),
              ] else ...[
                Text(e.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(label: Text(e.status)),
                    if (e.category.isNotEmpty) Chip(label: Text(e.category)),
                    if (e.region.isNotEmpty) Chip(label: Text(e.region)),
                  ],
                ),
                if (e.image case final image?) ...[
                  Text(
                    image['credit'] as String,
                    style: const TextStyle(fontSize: 10),
                  ),
                  TextButton(
                    onPressed: () =>
                        openSource(context, image['sourceUrl'] as String),
                    child: const Text('منبع همین تصویر'),
                  ),
                ],
                if (e.sourceId == 'town') EntryFacts(entry: e),
                if (e.kind == 'cheats') CheatPanel(entry: e),
                if (e.sourceId == 'town' &&
                    ['vehicles', 'weapons'].contains(e.kind))
                  OutlinedButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => ComparisonDialog(
                        entry: e,
                        entries: widget.catalog.entries
                            .where(
                              (r) =>
                                  r.kind == e.kind &&
                                  r.sourceId == 'town' &&
                                  (!r.spoiler ||
                                      widget.library.spoilers ||
                                      r.id == e.id),
                            )
                            .toList(),
                      ),
                    ),
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('مقایسه با مورد دیگر'),
                  ),
                if (e.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: SelectableText(
                      e.description,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                if (e.speculative)
                  const Text(
                    'این اطلاعات حدسی است و حضور یا مشخصات آن در بازی تأیید نشده است.',
                  ),
                if (e.sourceVerified)
                  const Text(
                    'منبع این مورد را مستند به تریلر یا وب‌سایت رسمی دانسته است؛ این برچسب به‌معنای تأیید مستقل همهٔ جزئیات نیست.',
                  ),
                if (e.position case final p?)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'دقت موقعیت: ${p.precision}\nدستگاه مختصات: ${p.frame}${!e.onGameMap ? '\nاین مختصات به قاب نقشهٔ تعاملی منتقل نشده است.' : ''}',
                    ),
                  ),
                if (widget.onMap != null)
                  OutlinedButton.icon(
                    onPressed: widget.onMap,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('نمایش در نقشهٔ مکان‌ها'),
                  ),
                ExpansionTile(
                  title: const Text('جزئیات ثبت‌شده در منبع'),
                  children: [
                    SelectableText(
                      const JsonEncoder.withIndent('  ').convert(e.details),
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () =>
                          perform(context, () => l.toggle('favorites', e.id)),
                      icon: Icon(
                        l.favorites.contains(e.id)
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                      ),
                      label: const Text('علاقه‌مندی'),
                    ),
                    if (const [
                      'locations',
                      'secrets',
                      'collectibles',
                      'missions',
                      'side_missions',
                      'story_tasks',
                      'activities',
                    ].contains(e.kind))
                      OutlinedButton.icon(
                        onPressed: () =>
                            perform(context, () => l.toggle('completed', e.id)),
                        icon: Icon(
                          l.completed.contains(e.id)
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                        ),
                        label: Text(
                          l.completed.contains(e.id)
                              ? 'انجام شده'
                              : 'ثبت انجام / پیداشدن',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: note,
                  maxLines: 3,
                  maxLength: 10000,
                  decoration: const InputDecoration(labelText: 'یادداشت شخصی'),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => perform(context, () async {
                      await l.saveNote(e.id, note.text);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('یادداشت ذخیره شد')),
                        );
                      }
                    }),
                    child: const Text('ذخیرهٔ یادداشت'),
                  ),
                ),
                const Divider(),
                Text(s.attribution, style: const TextStyle(fontSize: 12)),
                Text(
                  '${s.license} · revision ${s.revision.substring(0, 7)}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 11),
                ),
                TextButton.icon(
                  onPressed: () => openSource(context, e.sourceUrl),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('بازکردن منبع'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class CollectionView extends StatelessWidget {
  const CollectionView({
    super.key,
    required this.catalog,
    required this.library,
    required this.onOpen,
  });
  final Catalog catalog;
  final LibraryStore library;
  final ValueChanged<CatalogEntry> onOpen;
  @override
  Widget build(BuildContext context) {
    final saved = catalog.visibleEntries
        .where(
          (e) =>
              library.favorites.contains(e.id) ||
              library.completed.contains(e.id) ||
              library.note(e.id).isNotEmpty,
        )
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            spacing: 16,
            children: [
              Text('${library.favorites.length} علاقه‌مندی'),
              Text('${library.completed.length} انجام‌شده'),
              const Text('پیشرفت شخصی؛ درصد تکمیل کل بازی نیست'),
            ],
          ),
        ),
        Expanded(
          child: saved.isEmpty
              ? const EmptyView(
                  text:
                      'هنوز چیزی ذخیره نکرده‌ای.\nاز نقشه یا دانشنامه شروع کن.',
                )
              : ListView.builder(
                  itemCount: saved.length,
                  itemBuilder: (context, i) => EntryTile(
                    entry: saved[i],
                    library: library,
                    onTap: () => onOpen(saved[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.catalog, required this.library});
  final Catalog catalog;
  final LibraryStore library;
  Future<void> backup(BuildContext context, bool restore) => showDialog<void>(
    context: context,
    builder: (_) => BackupDialog(library: library, restore: restore),
  );

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      SwitchListTile(
        title: const Text('تم تیره'),
        value: library.dark,
        onChanged: (v) => perform(context, () => library.setting('dark', v)),
      ),
      SwitchListTile(
        title: const Text('نمایش اسپویل'),
        subtitle: const Text('نام و جزئیات رازها و کلکسیونی‌ها'),
        value: library.spoilers,
        onChanged: (v) =>
            perform(context, () => library.setting('spoilers', v)),
      ),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.copy_all_outlined),
        title: const Text('گرفتن پشتیبان'),
        onTap: () => backup(context, false),
      ),
      ListTile(
        leading: const Icon(Icons.restore),
        title: const Text('بازیابی پشتیبان'),
        subtitle: const Text('جایگزینی مجموعهٔ فعلی با JSON معتبر'),
        onTap: () => backup(context, true),
      ),
      const Divider(),
      const Text(
        'منابع و مجوزها',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      ...catalog.sources.map(
        (s) => Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.attribution),
                Text(s.license),
                SelectableText(
                  s.revision,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 11),
                ),
                TextButton(
                  onPressed: () => openSource(context, s.url),
                  child: const Text('مشاهدهٔ مخزن منبع'),
                ),
              ],
            ),
          ),
        ),
      ),
      const Text(
        'داده‌ها و نقشهٔ مکان‌ها: Open GTA 6 Map و مشارکت‌کنندگان، CC BY 4.0؛ نمادهای Lucide با مجوز ISC. پوستر رسمی، تصاویر بازی و آثار Rockstar / Take-Two شامل مجوز آزاد داده‌ها نیستند. مکان‌های جامعهٔ کاربران لزوماً تأیید مستقل نشده‌اند.',
      ),
      TextButton(
        onPressed: () =>
            openSource(context, 'https://creativecommons.org/licenses/by/4.0/'),
        child: const Text('متن مجوز CC BY 4.0'),
      ),
      const Text(
        'این اپ یک پروژهٔ غیررسمی طرفداران است و وابستگی یا تأیید Rockstar Games و Take-Two Interactive ندارد. علائم تجاری متعلق به صاحبانشان است. راهنمای متنی و تصاویر اختصاصی سایت‌های مرجع کپی نشده‌اند.',
      ),
      const SizedBox(height: 16),
      const Text(
        'ساخته‌شده برای Sahand Rezvan · نسخهٔ توسعه 0.3.0+4',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      const Text(
        'مجوزهای نرم‌افزار',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      TextButton(
        onPressed: () =>
            showLicensePage(context: context, applicationName: 'Leonida Guide'),
        child: const Text('نمایش مجوزها'),
      ),
    ],
  );
}

class BackupDialog extends StatefulWidget {
  const BackupDialog({super.key, required this.library, required this.restore});
  final LibraryStore library;
  final bool restore;
  @override
  State<BackupDialog> createState() => _BackupDialogState();
}

class _BackupDialogState extends State<BackupDialog> {
  late final controller = TextEditingController(
    text: widget.restore ? '' : widget.library.export(),
  );
  bool busy = false;
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.restore) {
        await widget.library.restore(controller.text);
        if (mounted) Navigator.pop(context);
      } else {
        await Clipboard.setData(ClipboardData(text: controller.text));
        if (mounted) {
          setState(() {
            error = 'پشتیبان کپی شد؛ آن را در یک فایل متنی نگه دار.';
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error =
              'پشتیبان نامعتبر است یا ذخیره انجام نشد؛ داده‌های فعلی حفظ شدند.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.restore ? 'بازیابی پشتیبان' : 'پشتیبان پیشرفت و یادداشت‌ها',
    ),
    content: SizedBox(
      width: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.restore)
            const Text(
              'بازیابی، مجموعه و تنظیمات فعلی را با محتوای این پشتیبان جایگزین می‌کند.',
            ),
          TextField(
            controller: controller,
            readOnly: !widget.restore,
            minLines: 4,
            maxLines: 8,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(hintText: 'JSON'),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('بستن'),
      ),
      TextButton(
        onPressed: busy ? null : submit,
        child: Text(widget.restore ? 'بازیابی' : 'کپی پشتیبان'),
      ),
    ],
  );
}

const factLabels = <String, String>{
  'manufacturer': 'سازنده',
  'price': 'قیمت در بازی',
  'seats': 'تعداد صندلی',
  'drivetrain': 'انتقال قدرت',
  'real_life': 'الهام از دنیای واقعی',
  'edition': 'نسخه',
  'mode': 'حالت بازی',
  'chapter': 'فصل / مجموعه',
  'protagonist': 'شخصیت قابل بازی',
  'order': 'ترتیب در منبع',
  'clip_size': 'ظرفیت خشاب',
  'unlock': 'روش دسترسی',
  'attachments': 'تجهیزات جانبی',
  'top_speed_mph': 'سرعت بیشینه (مایل بر ساعت)',
};
const statLabels = <String, String>{
  'speed': 'سرعت',
  'acceleration': 'شتاب',
  'handling': 'کنترل',
  'offroad': 'آفرود',
  'strength': 'استحکام',
  'damage': 'قدرت آسیب',
  'fire_rate': 'نرخ شلیک',
  'accuracy': 'دقت',
  'range': 'برد',
};
String factValue(dynamic value) {
  if (value == null || value == '') return 'ثبت نشده';
  return switch (value) {
    'jason' => 'جیسون',
    'lucia' => 'لوسیا',
    'both' => 'هر دو',
    'either' => 'یکی از دو شخصیت',
    _ => value.toString(),
  };
}

class EntryFacts extends StatelessWidget {
  const EntryFacts({super.key, required this.entry});
  final CatalogEntry entry;
  @override
  Widget build(BuildContext context) {
    final d = entry.details,
        stats = statLabels.entries.where((s) => d.containsKey(s.key)).toList();
    final fields = factLabels.entries
        .where((s) => d.containsKey(s.key))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        ...fields.map(
          (f) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    f.value,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
                Expanded(child: SelectableText(factValue(d[f.key]))),
              ],
            ),
          ),
        ),
        if (stats.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'امتیازهای ثبت‌شده در منبع (از ۱۰)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const Text(
            'این نوارها اندازه‌گیری فیزیکی نیستند.',
            style: TextStyle(fontSize: 11),
          ),
          ...stats.map((s) {
            final v = d[s.key] as num?;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(s.value)),
                      Text(
                        v == null ? 'ثبت نشده' : '${v.toString()} / 10',
                        textDirection: TextDirection.ltr,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  if (v != null)
                    LinearProgressIndicator(
                      value: (v / 10).clamp(0, 1),
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(4),
                    ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 12),
        Text(
          'تاریخ دادهٔ منبع: ${d['datasetUpdated']}',
          style: const TextStyle(fontSize: 11),
        ),
      ],
    );
  }
}

class ComparisonDialog extends StatefulWidget {
  const ComparisonDialog({
    super.key,
    required this.entry,
    required this.entries,
  });
  final CatalogEntry entry;
  final List<CatalogEntry> entries;
  @override
  State<ComparisonDialog> createState() => _ComparisonDialogState();
}

class _ComparisonDialogState extends State<ComparisonDialog> {
  late CatalogEntry other = widget.entries.firstWhere(
    (e) => e.id != widget.entry.id,
    orElse: () => widget.entry,
  );
  @override
  Widget build(BuildContext context) {
    final a = widget.entry, b = other, fields = {...statLabels, ...factLabels};
    return AlertDialog(
      title: const Text('مقایسهٔ اطلاعات منبع'),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                a.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 100,
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: EntryArtwork(entry: a),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: EntryArtwork(entry: b),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              DropdownButton<String>(
                isExpanded: true,
                value: b.id,
                items: widget.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.id,
                        child: Text(
                          e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() {
                  other = widget.entries.firstWhere((e) => e.id == v);
                }),
              ),
              const Text(
                'ستون اول: مورد فعلی · ستون دوم: انتخاب جدید',
                style: TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 12),
              ...fields.entries
                  .where(
                    (f) =>
                        a.details.containsKey(f.key) ||
                        b.details.containsKey(f.key),
                  )
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${f.value}${statLabels.containsKey(f.key) ? ' (از ۱۰)' : ''}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(factValue(a.details[f.key])),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(factValue(b.details[f.key])),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              const Text(
                'Source: gtatown.com · CC BY 4.0',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('بستن'),
        ),
      ],
    );
  }
}
