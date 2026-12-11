import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';

class EntryVisualSpec {
  const EntryVisualSpec(this.path, this.caption, {this.position, this.crop});
  final String? path;
  final String caption;
  final MapPosition? position;
  final Rect? crop;
  factory EntryVisualSpec.resolve(CatalogEntry entry, {bool hidden = false}) {
    if (hidden) return const EntryVisualSpec(null, 'اسپویل پنهان');
    if (entry.image case final photo?) {
      final rect = photo['crop'] as List?;
      return EntryVisualSpec(
        photo['path'] as String,
        photo['caption'] as String,
        crop: rect == null
            ? null
            : Rect.fromLTWH(
                (rect[0] as num).toDouble(),
                (rect[1] as num).toDouble(),
                (rect[2] as num).toDouble(),
                (rect[3] as num).toDouble(),
              ),
      );
    }
    if (entry.onGameMap) {
      return EntryVisualSpec(
        'assets/map/gameplay.webp',
        'نمای نقشهٔ منبع؛ عکس محل نیست',
        position: entry.position,
      );
    }
    return const EntryVisualSpec(null, 'تصویر معتبر موجود نیست');
  }
}

class EntryArtwork extends StatelessWidget {
  const EntryArtwork({
    super.key,
    required this.entry,
    this.hidden = false,
    this.showCaption = true,
  });
  final CatalogEntry entry;
  final bool hidden, showCaption;
  @override
  Widget build(BuildContext context) {
    final spec = EntryVisualSpec.resolve(entry, hidden: hidden);
    return Semantics(
      label: spec.caption,
      image: spec.path != null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (spec.path == null)
            ColoredBox(
              color: const Color(0xff17242c),
              child: Center(
                child: Icon(
                  hidden
                      ? Icons.lock_outline
                      : Icons.image_not_supported_outlined,
                  color: Colors.white38,
                  size: 26,
                ),
              ),
            )
          else if (spec.crop != null || spec.position != null)
            SourceImageRegion(
              path: spec.path!,
              crop: spec.crop,
              position: spec.position,
            )
          else
            Image.asset(
              spec.path!,
              fit: BoxFit.cover,
              cacheWidth: 800,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xff17242c),
                child: Icon(Icons.broken_image_outlined, color: Colors.white38),
              ),
            ),
          if (showCaption)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ColoredBox(
                color: const Color(0xd5101720),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    spec.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 9),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CategoryArtwork extends StatelessWidget {
  const CategoryArtwork({
    super.key,
    required this.kind,
    this.entries = const [],
  });
  final String kind;
  final List<CatalogEntry> entries;
  @override
  Widget build(BuildContext context) {
    final candidates = entries.where(
      (e) => e.kind == kind && e.image != null && !e.spoiler,
    );
    if (kind != 'locations' && candidates.isNotEmpty) {
      return EntryArtwork(entry: candidates.first, showCaption: false);
    }
    return Image.asset(
      kind == 'locations'
          ? 'assets/map/official-leonida.webp'
          : 'assets/official/vice-city.webp',
      fit: BoxFit.cover,
      cacheWidth: 640,
      excludeFromSemantics: true,
    );
  }
}

class SourceImageRegion extends StatefulWidget {
  const SourceImageRegion({
    super.key,
    required this.path,
    this.crop,
    this.position,
  });
  final String path;
  final Rect? crop;
  final MapPosition? position;
  @override
  State<SourceImageRegion> createState() => _SourceImageRegionState();
}

class _SourceImageRegionState extends State<SourceImageRegion> {
  ImageStream? stream;
  ImageInfo? info;
  late final ImageStreamListener listener = ImageStreamListener((image, _) {
    if (!mounted) {
      image.dispose();
      return;
    }
    final old = info;
    setState(() {
      info = image;
    });
    old?.dispose();
  });
  void resolve() {
    final next = AssetImage(
      widget.path,
    ).resolve(createLocalImageConfiguration(context));
    if (next.key == stream?.key) return;
    stream?.removeListener(listener);
    stream = next;
    stream!.addListener(listener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    resolve();
  }

  @override
  void didUpdateWidget(covariant SourceImageRegion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) resolve();
  }

  @override
  void dispose() {
    stream?.removeListener(listener);
    info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff17242c),
    child: info == null
        ? const SizedBox.expand()
        : CustomPaint(
            painter: _RegionPainter(info!, widget.crop, widget.position),
            size: Size.infinite,
          ),
  );
}

class _RegionPainter extends CustomPainter {
  const _RegionPainter(this.info, this.crop, this.position);
  final ImageInfo info;
  final Rect? crop;
  final MapPosition? position;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final image = info.image,
        w = image.width.toDouble(),
        h = image.height.toDouble();
    Rect src;
    if (crop != null) {
      src = crop!;
    } else {
      final cw = math.min(w, w * .19),
          ch = math.min(h, cw / size.aspectRatio),
          p = position!;
      src = Rect.fromLTWH(
        (p.x * w - cw / 2).clamp(0, w - cw),
        (p.y * h - ch / 2).clamp(0, h - ch),
        cw,
        ch,
      );
    }
    final fitted = applyBoxFit(BoxFit.cover, src.size, size);
    final source = Alignment.center.inscribe(fitted.source, src);
    canvas.drawImageRect(
      image,
      source,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
    if (position case final p?) {
      final point = Offset(
        (p.x * w - source.left) / source.width * size.width,
        (p.y * h - source.top) / source.height * size.height,
      );
      canvas.drawCircle(point, 5, Paint()..color = const Color(0xff101820));
      canvas.drawCircle(point, 3, Paint()..color = const Color(0xffffb5ce));
    }
  }

  @override
  bool shouldRepaint(covariant _RegionPainter old) =>
      old.info != info || old.crop != crop || old.position != position;
}
