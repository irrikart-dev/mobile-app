import 'package:flutter/material.dart';

import '../../../../components/catalog_image.dart';
import '../../../../components/ui/ui.dart';
import 'fullscreen_gallery.dart';
import 'gallery_video.dart';

/// Full-bleed PDP gallery: swipeable photos floating on a sage field, then
/// the product video (if any) as the last slide, with pill page dots. The
/// content sheet overlaps its bottom [overlap] pixels, so the slides and dots
/// sit above that band. Tapping a photo opens [FullscreenGallery] at that
/// page; the video plays in place.
///
/// Catalogue photos are shot on white; in light mode they're multiplied into
/// the sage so the product appears to sit directly on the page. Dark mode
/// can't do that without muddying the photo, so it shows the photo on its
/// own rounded plate instead.
class ProductGallery extends StatefulWidget {
  const ProductGallery({
    super.key,
    required this.images,
    required this.isRemote,
    required this.height,
    this.videoUrl,
    this.overlap = 0,
    this.dimmed = false,
  });

  final List<String> images;
  final bool isRemote;

  /// Shown after the photos. Null or empty for no video.
  final String? videoUrl;

  /// Total height, including the status-bar area it extends under.
  final double height;

  /// How much of the bottom is covered by the content sheet.
  final double overlap;

  /// Fades the photo slightly — used when the selected option is out of stock.
  final bool dimmed;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _controller = PageController();
  int _page = 0;

  bool get _hasVideo => widget.videoUrl?.trim().isNotEmpty ?? false;
  int get _slides => widget.images.length + (_hasVideo ? 1 : 0);

  @override
  void didUpdateWidget(covariant ProductGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= _slides && _page > 0) {
      _page = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Bundled `assets/` paths are always local, whatever the product says.
  bool _isRemote(String? src) =>
      widget.isRemote && !(src?.startsWith('assets/') ?? false);

  Future<void> _openViewer() async {
    if (widget.images.isEmpty) return;
    final page = await FullscreenGallery.open(
      context,
      images: widget.images,
      isRemote: widget.isRemote,
      initialPage: _page,
    );
    if (!mounted || page == null || page == _page) return;
    if (_controller.hasClients) _controller.jumpToPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final images = widget.images;
    final multi = _slides > 1;
    final top = MediaQuery.paddingOf(context).top;
    const dotsBand = AppSpacing.xlPlus;

    final noPhoto = Padding(
      padding: EdgeInsets.only(top: top, bottom: widget.overlap),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 48, color: c.textMuted),
          const SizedBox(height: AppSpacing.sm),
          Text('Photo coming soon', style: context.text.captionMuted),
        ],
      ),
    );

    // Full-bleed: the photo fills the whole gallery, edge to edge and up under
    // the status bar, with the back / wishlist / cart buttons floating over it
    // (client feedback: no empty or black space around the product).
    Widget photo(String src) {
      return Semantics(
        button: true,
        label: 'Product photo, tap to view full screen',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openViewer,
          child: AnimatedOpacity(
            opacity: widget.dimmed ? 0.5 : 1,
            duration: AppDurations.normal,
            child: CatalogImage(
              source: src,
              isRemote: _isRemote(src),
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
    }

    Widget slide(int i) {
      if (i < images.length) return photo(images[i]);
      if (!_hasVideo) return noPhoto;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          top + AppSpacing.xxxl,
          AppSpacing.md,
          widget.overlap + dotsBand,
        ),
        child: Center(child: GalleryVideo(url: widget.videoUrl!)),
      );
    }

    final onVideo = _hasVideo && _page >= images.length;
    return SizedBox(
      height: widget.height,
      child: ColoredBox(
        color: images.isEmpty || onVideo ? c.tint : Colors.white,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              physics: multi ? null : const NeverScrollableScrollPhysics(),
              itemCount: multi ? _slides : 1,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => slide(i),
            ),
            // soft scrim under the status bar and floating buttons, so they
            // read on a light photo
            if (images.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: top + 72,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.28),
                          Colors.black.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (multi)
              Positioned(
                left: 0,
                right: 0,
                bottom: widget.overlap + AppSpacing.smd,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.32),
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      child: GalleryDots(
                        count: _slides,
                        index: _page,
                        videoLast: _hasVideo,
                        activeColor: Colors.white,
                        inactiveColor: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Animated pill page indicator — the active page stretches into a pill.
/// [videoLast] draws the last one as a play mark, so the video is findable
/// from the first photo.
class GalleryDots extends StatelessWidget {
  const GalleryDots({
    super.key,
    required this.count,
    required this.index,
    this.videoLast = false,
    this.activeColor,
    this.inactiveColor,
  });

  final int count;
  final int index;
  final bool videoLast;
  final Color? activeColor;
  final Color? inactiveColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          if (videoLast && i == count - 1)
            Padding(
              padding: const EdgeInsets.only(left: 1),
              child: Icon(
                Icons.play_arrow_rounded,
                size: 18,
                color: i == index ? (activeColor ?? c.primary) : c.textMuted,
              ),
            )
          else
            AnimatedContainer(
              duration: AppDurations.fast,
              curve: AppCurves.standard,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == index
                    ? (activeColor ?? c.primary)
                    : (inactiveColor ?? c.borderStrong),
                borderRadius: AppRadius.pillAll,
              ),
            ),
      ],
    );
  }
}
