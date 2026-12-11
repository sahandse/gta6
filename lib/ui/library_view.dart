import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/article_store.dart';
import '../models/article.dart';
import 'article_cover.dart';
import 'article_page.dart';

const articleSections = <String, String>{
  'guides': 'راهنماها',
  'news': 'خبرها',
  'in_brief': 'خبر کوتاه',
  'deals': 'پیشنهاد خرید',
  'map_categories': 'نقشه · دسته‌ها',
  'topics': 'موضوع‌ها',
  'wiki_vehicles': 'ویکی · خودروها',
  'wiki_weapons': 'ویکی · سلاح‌ها',
  'wiki_animals': 'ویکی · حیوان‌ها',
  'wiki_pages': 'ویکی · برگه‌ها',
  'tools': 'ابزارها',
  'site_pages': 'برگه‌های سایت',
};

String articleSectionLabel(String section) =>
    articleSections[section] ?? section;

/// Lists every article of the source site: guides, news and the wiki pages.
class LibraryView extends StatefulWidget {
  const LibraryView({
    super.key,
    required this.store,
    required this.initialSection,
  });

  final ArticleStore store;
  final String initialSection;

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  late String section = widget.initialSection;
  final query = TextEditingController();
  String filter = '';
  int limit = 60;
  Set<String> hits = const {};
  bool searchPending = false;
  int searchToken = 0;
  Timer? debounce;

  @override
  void dispose() {
    debounce?.cancel();
    query.dispose();
    super.dispose();
  }

  bool get searching => filter.trim().isNotEmpty;

  void onQueryChanged(String value) {
    debounce?.cancel();
    final token = ++searchToken;
    setState(() {
      filter = value;
      limit = 60;
      hits = const {};
      searchPending = searching;
    });
    if (!searching) return;
    debounce = Timer(const Duration(milliseconds: 250), () async {
      final found = await widget.store.search(value);
      if (!mounted || token != searchToken) return;
      setState(() {
        hits = found;
        searchPending = false;
      });
    });
  }

  List<Article> get results {
    final index = widget.store.index;
    if (index == null) return const [];
    if (!searching) {
      return index.articles
          .where((a) => a.section == section)
          .toList(growable: false);
    }
    return index.articles
        .where((a) => a.matches(filter) || hits.contains(a.id))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.store.index;
    if (index == null) {
      return Center(
        child: Text(widget.store.error ?? 'کتابخانه در دسترس نیست.'),
      );
    }
    final counts = index.counts;
    final rows = results;
    final visible = rows.take(limit).toList(growable: false);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: query,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: searching
                  ? 'جست‌وجو در ${index.articles.length} صفحهٔ کتابخانه'
                  : 'جست‌وجو در ${articleSectionLabel(section)}',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: onQueryChanged,
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final entry in articleSections.entries)
                if (counts[entry.key] != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: ChoiceChip(
                      label: Text('${entry.value} ${counts[entry.key]}'),
                      selected: section == entry.key,
                      onSelected: (_) => setState(() {
                        section = entry.key;
                        limit = 60;
                      }),
                    ),
                  ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: searchPending
                      ? const CircularProgressIndicator()
                      : const Text('نتیجه‌ای پیدا نشد.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount:
                      visible.length + (rows.length > visible.length ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == visible.length) {
                      return Center(
                        child: TextButton(
                          onPressed: () => setState(() => limit += 60),
                          child: Text(
                            '${rows.length - visible.length} مورد بیشتر',
                          ),
                        ),
                      );
                    }
                    final article = visible[i];
                    return ArticleCard(
                      article: article,
                      showSection: searching,
                      onTap: () => openArticle(context, widget.store, article),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// One article in the library list: cover, title, excerpt and its details.
class ArticleCard extends StatelessWidget {
  const ArticleCard({
    super.key,
    required this.article,
    required this.onTap,
    this.showSection = false,
  });

  final Article article;
  final VoidCallback onTap;
  final bool showSection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = [
      if (showSection) articleSectionLabel(article.section),
      if (article.published.isNotEmpty) article.published,
      if (article.category.isNotEmpty) article.category,
      '${article.words} واژه',
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArticleCover(url: article.image),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    textDirection: TextDirection.ltr,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (article.summary.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      article.summary,
                      textDirection: TextDirection.ltr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> openArticle(
  BuildContext context,
  ArticleStore store,
  Article article,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ArticlePage(article: article, store: store),
  ),
);
