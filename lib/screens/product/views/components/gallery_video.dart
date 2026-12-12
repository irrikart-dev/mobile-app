import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/webview.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../../components/catalog_image.dart';
import '../../../../components/ui/ui.dart';

/// The 11-character video id in any YouTube link an admin might paste
/// (watch, youtu.be, shorts, embed, live). Null when it isn't one.
String? youtubeId(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null) return null;
  final host = uri.host.replaceFirst(RegExp(r'^(www|m|music)\.'), '');
  final path = uri.pathSegments;
  final id = switch (host) {
    'youtu.be' => path.firstOrNull,
    'youtube.com' || 'youtube-nocookie.com' => uri.queryParameters['v'] ??
        (path.length > 1 && const {'shorts', 'embed', 'live'}.contains(path[0])
            ? path[1]
            : null),
    _ => null,
  };
  return id != null && RegExp(r'^[\w-]{11}$').hasMatch(id) ? id : null;
}

/// The gallery's last slide: the product video. Shows the thumbnail until
/// tapped, then plays YouTube in the same spot. Swiping to another slide
/// disposes this widget, which stops the video.
///
/// Links that aren't YouTube, and videos whose owner blocks embedding, open
/// outside the app instead.
class GalleryVideo extends StatefulWidget {
  const GalleryVideo({super.key, required this.url});

  final String url;

  @override
  State<GalleryVideo> createState() => _GalleryVideoState();
}

class _GalleryVideoState extends State<GalleryVideo> {
  late final String? _id = youtubeId(widget.url);
  YoutubePlayerController? _player;
  StreamSubscription<YoutubePlayerValue>? _events;
  bool _blocked = false;

  bool get _external => _id == null || _blocked;

  void _play() {
    if (_external) {
      unawaited(_openOutside());
      return;
    }
    final player = YoutubePlayerController.fromVideoId(
      videoId: _id!,
      autoPlay: true,
      params: const YoutubePlayerParams(
        enableCaption: false,
        strictRelatedVideos: true,
      ),
    );
    unawaited(player.webViewController.setBackgroundColor(Colors.black));
    _events = player.stream.listen((value) {
      if (!value.hasError || !mounted) return;
      _close();
      setState(() => _blocked = true);
    });
    unawaited(player.initWithParams(params: player.params));
    setState(() => _player = player);
  }

  Future<void> _openOutside() async {
    final uri = Uri.tryParse(widget.url.trim());
    final ok = uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) AppSnack.error(context, 'Could not open the video.');
  }

  void _close() {
    unawaited(_events?.cancel());
    unawaited(_player?.close());
    _events = null;
    _player = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another page opened on top: don't keep talking underneath it.
    if (ModalRoute.isCurrentOf(context) == false) {
      unawaited(_player?.pauseVideo());
    }
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: AppRadius.lgAll,
        // The package's own player widget draws in an overlay, above the top
        // bar and the cart bar; a plain WebView stays inside the page.
        child: player != null
            ? WebViewWidget(controller: player.webViewController)
            : _Poster(id: _id, external: _external, onTap: _play),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({
    required this.id,
    required this.external,
    required this.onTap,
  });

  final String? id;
  final bool external;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // On top of video stills, so white on black in both themes.
    return Semantics(
      button: true,
      label: external ? 'Watch product video in browser' : 'Play product video',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.black),
            if (id != null)
              CatalogImage(
                source: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
              ),
            ColoredBox(color: Colors.black.withValues(alpha: 0.2)),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 38,
                  color: Colors.black,
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.smd,
              bottom: AppSpacing.smd,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.smd - 2,
                  vertical: AppSpacing.xs + 1,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  external ? 'Opens outside the app' : 'Product video',
                  style: context.text.badge.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
