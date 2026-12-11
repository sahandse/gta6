import 'package:material_ui/material_ui.dart';

import '../data/article_store.dart';
import '../models/article.dart';
import 'article_cover.dart';
import 'library_view.dart';
import 'shell.dart';

/// Reads one article: summary, wiki facts, full text and its sources.
class ArticlePage extends StatefulWidget {
  const ArticlePage({super.key, required this.article, required this.store});

  final Article article;
  final ArticleStore store;

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  late final Future<ArticleBody?> body = widget.store.body(widget.article);

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          articleSectionLabel(article.section),
          style: theme.textTheme.titleMedium,
        ),
        actions: [
          IconButton(
            tooltip: 'صفحهٔ اصلی منبع',
            onPressed: article.url.isEmpty
                ? null
                : () => openSource(context, article.url),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: FutureBuilder<ArticleBody?>(
        future: body,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('متن مقاله خوانده نشد.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final body = snapshot.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              if (article.image.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ArticleCover(url: article.image),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                article.title,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                [
                  if (article.published.isNotEmpty) article.published,
                  if (article.category.isNotEmpty) article.category,
                  '${article.words} واژه',
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              if (article.specs.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final row in article.specs.entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${row.key}: ${row.value}',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.labelMedium,
                        ),
                      ),
                  ],
                ),
              ],
              if (article.summary.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border(
                      right: BorderSide(
                        color: theme.colorScheme.primary,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text(
                    article.summary,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ArticleText(body?.body ?? ''),
              if ((body?.sources ?? const []).isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('منابع', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                for (final source in body!.sources)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      source.label,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 16),
                    onTap: source.url.isEmpty
                        ? null
                        : () => openSource(context, source.url),
                  ),
              ],
              const SizedBox(height: 16),
              Text(
                'متن از GTA6 LIFE · ${article.url}',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.labelSmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Renders the plain text of an article: headings, numbered steps, bullets.
class ArticleText extends StatelessWidget {
  const ArticleText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blocks = <Widget>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) {
        blocks.add(const SizedBox(height: 8));
      } else if (line.startsWith('### ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Text(
              line.substring(4),
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleSmall,
            ),
          ),
        );
      } else if (line.startsWith('## ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text(
              line.substring(3),
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      } else if (line.startsWith('- ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  ', textDirection: TextDirection.ltr),
                Expanded(
                  child: Text(
                    line.substring(2),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              line,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }
}
