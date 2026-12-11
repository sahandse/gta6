import 'package:material_ui/material_ui.dart';

/// Shows the cover image of an article and hides it when it cannot load.
class ArticleCover extends StatefulWidget {
  const ArticleCover({super.key, required this.url});

  final String url;

  @override
  State<ArticleCover> createState() => _ArticleCoverState();
}

class _ArticleCoverState extends State<ArticleCover> {
  bool failed = false;

  @override
  void didUpdateWidget(ArticleCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) failed = false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.isEmpty || failed) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Image.network(
        widget.url,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, _) =>
            frame == null ? const SizedBox.shrink() : child,
        errorBuilder: (context, error, stack) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => failed = true);
          });
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
