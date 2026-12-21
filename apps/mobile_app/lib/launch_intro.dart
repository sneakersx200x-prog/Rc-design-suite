import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Whether the opening film plays on every launch. One place to change it.
///
/// It is true because he asked for it on every open. It was a first-launch and
/// version-change flag before that, and the flag is gone: there is one switch
/// and this is it.
const bool kIntroPlaysEveryLaunch = true;

/// The opening film, laid over the static splash.
///
/// The first thing drawn is a still of the film's own first frame, so a cold
/// start never shows black while the decoder starts: the tile is on screen from
/// the first paint, and the film takes over the moment it has a frame of its
/// own. The film is always muted, a tap anywhere ends it, and every failure -
/// a missing asset, a decoder that will not start, a platform with no video at
/// all - removes the overlay and leaves the splash that was underneath it all
/// along. Nothing else waits on the film.
class LaunchIntro extends StatefulWidget {
  const LaunchIntro({super.key, required this.child});

  /// What is underneath: the static splash, built from the first frame, so a
  /// film that fails reveals a finished screen and not a black one.
  final Widget child;

  @override
  State<LaunchIntro> createState() => LaunchIntroState();
}

class LaunchIntroState extends State<LaunchIntro> {
  VideoPlayerController? _controller;
  bool _overlay = false;
  bool _ready = false;
  bool _finished = false;

  @visibleForTesting
  bool get overlayShown => _overlay;

  @visibleForTesting
  bool get videoReady => _ready;

  @override
  void initState() {
    super.initState();
    _overlay = kIntroPlaysEveryLaunch;
    if (_overlay) unawaited(_start());
  }

  Future<void> _start() async {
    try {
      final c = VideoPlayerController.asset('assets/brand/intro.mp4');
      _controller = c;
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(false);
      c.addListener(_onTick);
      await c.play();
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (_) {
      // The failure path is the point: no film, no black frame, straight to the
      // splash that is already on screen.
      _end();
    }
  }

  void _onTick() {
    final c = _controller;
    if (c == null) return;
    if (c.value.hasError) {
      _end();
      return;
    }
    if (c.value.duration > Duration.zero &&
        c.value.position >= c.value.duration) {
      _end();
    }
  }

  void _end() {
    if (_finished) return;
    _finished = true;
    final c = _controller;
    _controller = null;
    c?.removeListener(_onTick);
    c?.dispose();
    if (mounted) {
      setState(() {
        _overlay = false;
        _ready = false;
      });
    }
  }

  @override
  void dispose() {
    final c = _controller;
    c?.removeListener(_onTick);
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_overlay)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _end,
            child: ColoredBox(
              color: Colors.black,
              // The film is 9:16 and a tall phone is nearer 9:20. Contained, the
              // bars fall on the black field the film is already on, so nothing
              // is cropped and no bar is seen; covered, a quarter of his frame
              // would be cut away.
              child: Center(
                child: _ready && _controller != null
                    ? AspectRatio(
                        aspectRatio: _controller!.value.aspectRatio,
                        child: VideoPlayer(_controller!),
                      )
                    : AspectRatio(
                        aspectRatio: 9 / 16,
                        child: Image.asset(
                          'assets/brand/intro_first.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}
