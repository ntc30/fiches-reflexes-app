import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'app_background.dart';

String _formatDuration(Duration d) {
  final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (d.inHours > 0) {
    return '${d.inHours}:$mins:$secs';
  }
  return '$mins:$secs';
}

class VideoBox extends StatefulWidget {
  final String url;
  final bool autoPlay;
  const VideoBox({
    super.key,
    required this.url,
    this.autoPlay = false,
  });
  @override
  State<VideoBox> createState() => _VideoBoxState();
}

class _VideoBoxState extends State<VideoBox> {
  VideoPlayerController? _controller;
  bool ready = false;
  bool failed = false;
  bool muted = false;

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    _controller?.removeListener(_tick);
    await _controller?.dispose();
    if (!mounted) return;
    setState(() {
      ready = false;
      failed = false;
    });
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = c;
    c.addListener(_tick);
    try {
      await c.initialize();
      await c.setVolume(muted ? 0 : 1);
      if (widget.autoPlay) await c.play();
      if (mounted) setState(() => ready = true);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _controller?.removeListener(_tick);
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null || !ready) return;
    c.value.isPlaying ? c.pause() : c.play();
  }

  void _toggleMute() {
    final c = _controller;
    if (c == null || !ready) return;
    setState(() => muted = !muted);
    c.setVolume(muted ? 0 : 1);
  }

  Future<void> _openFullscreen() async {
    final c = _controller;
    if (c == null || !ready) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullscreenVideoPage(controller: c),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final playing = ready && c != null && c.value.isPlaying;
    final position = ready && c != null ? c.value.position : Duration.zero;
    final duration = ready && c != null ? c.value.duration : Duration.zero;
    final aspect = (ready && c != null && c.value.aspectRatio > 0)
        ? c.value.aspectRatio
        : 16 / 9;

    final layers = Stack(fit: StackFit.expand, children: [
      Container(color: Colors.black),
      if (ready && c != null) VideoPlayer(c),
      if (!ready && !failed)
        const Center(child: CircularProgressIndicator(color: sky)),
      if (failed)
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Vidéo indisponible',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _init,
                icon: const Icon(Icons.refresh, color: sky),
                label: const Text('Réessayer', style: TextStyle(color: sky)),
              ),
            ],
          ),
        ),
      if (ready && !playing)
        Center(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black45,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white70, width: 2),
            ),
            child: const Icon(Icons.play_arrow, color: Colors.white, size: 44),
          ),
        ),
      if (ready && c != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(8, 18, 4, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VideoProgressIndicator(
                  c,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: sky,
                    bufferedColor: Colors.white38,
                    backgroundColor: Colors.white24,
                  ),
                ),
                Row(children: [
                  IconButton(
                    iconSize: 22,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    tooltip: playing ? 'Pause' : 'Lecture',
                    icon: Icon(
                      playing ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    onPressed: _togglePlay,
                  ),
                  Text(
                    '${_formatDuration(position)} / ${_formatDuration(duration)}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const Spacer(),
                  IconButton(
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    tooltip: muted ? 'Activer le son' : 'Couper le son',
                    icon: Icon(
                      muted ? Icons.volume_off : Icons.volume_up,
                      color: Colors.white,
                    ),
                    onPressed: _toggleMute,
                  ),
                  IconButton(
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    tooltip: 'Plein écran',
                    icon: const Icon(Icons.fullscreen, color: Colors.white),
                    onPressed: _openFullscreen,
                  ),
                ]),
              ],
            ),
          ),
        ),
    ]);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: aspect,
        child: GestureDetector(
          onTap: ready ? _togglePlay : null,
          child: layers,
        ),
      ),
    );
  }
}

class _FullscreenVideoPage extends StatefulWidget {
  final VideoPlayerController controller;
  const _FullscreenVideoPage({required this.controller});
  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_tick);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_tick);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final playing = c.value.isPlaying;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: GestureDetector(
            onTap: () => playing ? c.pause() : c.play(),
            child: Stack(alignment: Alignment.center, children: [
              AspectRatio(
                aspectRatio: c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9,
                child: VideoPlayer(c),
              ),
              if (!playing)
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.play_arrow, color: Colors.white, size: 42),
                ),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(children: [
            IconButton(
              icon: Icon(playing ? Icons.pause : Icons.play_arrow, color: Colors.white),
              onPressed: () => playing ? c.pause() : c.play(),
            ),
            Expanded(
              child: VideoProgressIndicator(
                c,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: sky,
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${_formatDuration(c.value.position)} / ${_formatDuration(c.value.duration)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ]),
        ),
      ),
    );
  }
}
