import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/article_store.dart';
import '../models/article.dart';
import 'article_page.dart';

const articleSections = <String, String>{
  'guides': 'راهنماها',
  'news': 'خبرها',
  'in_brief': 'خبر کوتاه',
  'wiki_vehicles': 'ویکی · خودروها',
  'wiki_weapons': 'ویکی · سلاح‌ها',
  'wiki_animals': 'ویکی · حیوان‌ها',
  'wiki_pages': 'ویکی · برگه‌ها',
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
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount:
                      visible.length + (rows.length > visible.length ? 1 : 0),
                  separatorBuilder: (_, _) => const Divider(height: 1),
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
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        article.title,
                        textDirection: TextDirection.ltr,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          if (searching) articleSectionLabel(article.section),
                          if (article.published.isNotEmpty) article.published,
                          if (article.category.isNotEmpty) article.category,
                          '${article.words} واژه',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => openArticle(context, widget.store, article),
                    );
                  },
                ),
        ),
      ],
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
