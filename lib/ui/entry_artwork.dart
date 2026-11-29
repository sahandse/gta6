import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/catalog.dart';

/// Coverage is explicit: a registered map preview or category art, never an
/// invented item photograph. Hidden spoilers always use one neutral cover.
class EntryVisualSpec {
  const EntryVisualSpec(this.path, this.caption, {this.position});
  final String path, caption;
  final MapPosition? position;
  static String categoryPath(String kind) => switch (kind) {
    'vehicles' => 'assets/art/garage.webp',
    'weapons' => 'assets/art/arsenal.webp',
    'missions' ||
    'side_missions' ||
    'story_tasks' ||
    'characters' ||
    'secrets' ||
    'collectibles' ||
    'radio' => 'assets/art/dossier.webp',
    _ => 'assets/art/coast.webp',
  };
  factory EntryVisualSpec.resolve(CatalogEntry entry, {bool hidden = false}) {
    if (hidden) {
      return const EntryVisualSpec('assets/art/dossier.webp', 'اسپویل پنهان');
    }
    if (entry.onAtlas) {
      return EntryVisualSpec(
        'assets/map/basemap.webp',
        'نمای نقشه · تقریبی',
        position: entry.position,
      );
    }
    return EntryVisualSpec(categoryPath(entry.kind), 'کاور موضوعی');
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
      image: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (spec.position case final position?)
            MapCrop(position: position)
          else
            Image.asset(
              spec.path,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.25),
              cacheWidth: 640,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xff182c36),
                child: Icon(Icons.image_outlined, color: Colors.white54),
              ),
            ),
          if (hidden)
            const Center(
              child: Icon(
                Icons.lock_outline_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          if (showCaption)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ColoredBox(
                color: const Color(0xc0101720),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    spec.caption,
                    maxLines: 1,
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
  const CategoryArtwork({super.key, required this.kind});
  final String kind;
  @override
  Widget build(BuildContext context) => Image.asset(
    kind == 'locations'
        ? 'assets/map/basemap.webp'
        : EntryVisualSpec.categoryPath(kind),
    fit: BoxFit.cover,
    alignment: kind == 'locations'
        ? const Alignment(0.5, 0)
        : const Alignment(0, -0.3),
    cacheWidth: 640,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xff182c36)),
  );
}

class MapCrop extends StatefulWidget {
  const MapCrop({super.key, required this.position});
  final MapPosition position;
  @override
  State<MapCrop> createState() => _MapCropState();
}

class _MapCropState extends State<MapCrop> {
  ImageStream? stream;
  ImageInfo? info;
  late final ImageStreamListener listener = ImageStreamListener((image, _) {
    if (!mounted) {
      image.dispose();
      return;
    }
    final previous = info;
    setState(() {
      info = image;
    });
    previous?.dispose();
  });
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = const AssetImage(
      'assets/map/basemap.webp',
    ).resolve(createLocalImageConfiguration(context));
    if (next.key == stream?.key) return;
    stream?.removeListener(listener);
    stream = next;
    stream!.addListener(listener);
  }

  @override
  void dispose() {
    stream?.removeListener(listener);
    info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff1b3d48),
    child: info == null
        ? const SizedBox.expand()
        : CustomPaint(
            painter: _MapCropPainter(info!, widget.position),
            size: Size.infinite,
          ),
  );
}

class _MapCropPainter extends CustomPainter {
  const _MapCropPainter(this.info, this.position);
  final ImageInfo info;
  final MapPosition position;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final image = info.image,
        w = image.width.toDouble(),
        h = image.height.toDouble();
    final cropW = math.min(w, w * 0.19),
        cropH = math.min(h, cropW / size.aspectRatio);
    final px = position.x * w, py = position.y * h;
    final src = Rect.fromLTWH(
      (px - cropW / 2).clamp(0, w - cropW),
      (py - cropH / 2).clamp(0, h - cropH),
      cropW,
      cropH,
    );
    canvas.drawImageRect(
      image,
      src,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
    final center = Offset(
      (px - src.left) / src.width * size.width,
      (py - src.top) / src.height * size.height,
    );
    canvas.drawCircle(center, 5, Paint()..color = const Color(0xff151a20));
    canvas.drawCircle(center, 3, Paint()..color = const Color(0xffffb5ce));
  }

  @override
  bool shouldRepaint(covariant _MapCropPainter oldDelegate) =>
      oldDelegate.info != info || oldDelegate.position != position;
}
