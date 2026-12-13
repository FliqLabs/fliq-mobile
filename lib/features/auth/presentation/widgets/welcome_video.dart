import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class WelcomeVideo extends StatefulWidget {
  const WelcomeVideo({super.key, this.plays = true});

  static const asset = 'assets/videos/welcome.mp4';

  final bool plays;

  @override
  State<WelcomeVideo> createState() => _WelcomeVideoState();
}

class _WelcomeVideoState extends State<WelcomeVideo> {
  VideoPlayerController? _video;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (widget.plays) _start();
  }

  Future<void> _start() async {
    final video = VideoPlayerController.asset(
      WelcomeVideo.asset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _video = video;
    try {
      await video.initialize();
      await video.setVolume(0);
      await video.setLooping(true);
      if (!mounted) return;
      final still = MediaQuery.of(context).disableAnimations;
      if (!still) await video.play();
      if (mounted) setState(() => _ready = true);
    } on Object {
      return;
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    if (!_ready || video == null) return const ColoredBox(color: Colors.black);
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: video.value.size.width, height: video.value.size.height, child: VideoPlayer(video)),
    );
  }
}
