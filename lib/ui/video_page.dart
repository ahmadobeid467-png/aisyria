import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../ai/media_client.dart';
import '../state/app_state.dart';
import 'colors.dart';

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});
  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  final _ctrl = TextEditingController();
  final List<String> _frames = [];
  int _idx = 0;
  bool _playing = false;
  Timer? _t;
  bool _busy = false;
  String? _err;
  Uint8List? _picked;
  VideoPlayerController? _vc;
  bool _hfBusy = false;

  @override
  void dispose() {
    _t?.cancel();
    _vc?.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (f == null) return;
    final b = await f.readAsBytes();
    setState(() => _picked = b);
  }

  Future<void> _gen() async {
    if (_busy || _ctrl.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _err = null;
      _frames.clear();
      _playing = false;
      _t?.cancel();
    });
    try {
      final scenes = await MediaClient.sceneFrames(_ctrl.text.trim(), n: 6);
      String? ref;
      if (_picked != null) {
        ref = await MediaClient.upload(_picked!, 'frame.png');
      }
      final urls = <String>[
        for (final sc in scenes)
          MediaClient.imageUrl(
            prompt: sc,
            model: ref != null ? 'kontext' : 'flux',
            imageUrl: ref,
          ),
      ];
      if (!mounted) return;
      setState(() {
        _frames.addAll(urls);
        _idx = 0;
      });
      _startPlay();
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startPlay() {
    _t?.cancel();
    setState(() => _playing = true);
    _t = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (!mounted || _frames.isEmpty) return;
      setState(() => _idx = (_idx + 1) % _frames.length);
    });
  }

  void _toggle() {
    if (_playing) {
      _t?.cancel();
      setState(() => _playing = false);
    } else if (_frames.isNotEmpty) {
      _startPlay();
    }
  }

  Future<void> _hf() async {
    if (_hfBusy || _ctrl.text.trim().isEmpty) return;
    final s = context.read<AppState>();
    if (s.hfToken.isEmpty) {
      setState(() => _err = 'ضع توكن Hugging Face في الإعدادات لتوليد فيديو حقيقي');
      return;
    }
    setState(() {
      _hfBusy = true;
      _err = null;
    });
    try {
      final bytes = await MediaClient.hfVideo(s.hfVideo, _ctrl.text.trim(), s.hfToken);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/hf.mp4');
      await f.writeAsBytes(bytes);
      final vc = VideoPlayerController.file(f);
      await vc.initialize();
      await vc.setLooping(true);
      await vc.play();
      if (!mounted) return;
      setState(() {
        _vc = vc;
        _playing = false;
        _t?.cancel();
      });
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      if (mounted) setState(() => _hfBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg2, foregroundColor: kGold, title: const Text('فيديو')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        _player(),
        const SizedBox(height: 10),
        TextField(
          controller: _ctrl,
          maxLines: 2,
          style: const TextStyle(color: kTxt),
          decoration: InputDecoration(
            hintText: 'صف المشهد… أو الصق فكرة',
            hintStyle: const TextStyle(color: kDim),
            filled: true,
            fillColor: kBg2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _btn('توليد مشهد متحرك', Icons.auto_awesome, _busy ? null : _gen)),
          const SizedBox(width: 8),
          Expanded(child: _btn('فيديو حقيقي (HF)', Icons.movie_filter, _hfBusy ? null : _hf)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: _btn(
              _picked == null ? 'صورة بداية (اختياري)' : 'صورة البداية ✓',
              Icons.image,
              _pick,
            ),
          ),
          if (_picked != null)
            IconButton(
              onPressed: () => setState(() => _picked = null),
              icon: const Icon(Icons.close, color: kDim),
            ),
        ]),
        if (_err != null)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFC8102E).withAlpha(40),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC8102E)),
            ),
            child: Text(_err!, style: const TextStyle(color: Color(0xFFFFD7DC), fontSize: 12)),
          ),
      ]),
    );
  }

  Widget _player() {
    if (_vc != null) {
      final ar = _vc!.value.aspectRatio == 0 ? 16 / 9 : _vc!.value.aspectRatio;
      return AspectRatio(
        aspectRatio: ar,
        child: Stack(alignment: Alignment.center, children: [
          VideoPlayer(_vc!),
          IconButton(
            icon: Icon(_vc!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: kGold, size: 42),
            onPressed: () {
              setState(() {
                _vc!.value.isPlaying ? _vc!.pause() : _vc!.play();
              });
            },
          ),
        ]),
      );
    }
    if (_frames.isEmpty) {
      return Container(
        height: 240,
        decoration: BoxDecoration(
          color: kBg2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kGold.withAlpha(80)),
        ),
        child: Center(
          child: Text(_busy ? '…' : 'لا إطارات بعد', style: const TextStyle(color: kDim)),
        ),
      );
    }
    final url = _frames[_idx];
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 1,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Image.network(
              url,
              key: ValueKey(url),
              fit: BoxFit.cover,
              loadingBuilder: (c, w, p) => p == null
                  ? w
                  : Center(
                      child: CircularProgressIndicator(
                        color: kGold,
                        value: p.expectedTotalBytes != null
                            ? p.cumulativeBytesLoaded / p.expectedTotalBytes!
                            : null,
                      ),
                    ),
              errorBuilder: (c, e, s) => Container(
                color: kBg2,
                child: const Center(child: Icon(Icons.broken_image, color: kDim)),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
          onPressed: () => setState(() => _idx = (_idx - 1) % _frames.length),
          icon: const Icon(Icons.skip_previous, color: kGold),
        ),
        IconButton(
          onPressed: _toggle,
          icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle,
              color: kGold, size: 40),
        ),
        IconButton(
          onPressed: () => setState(() => _idx = (_idx + 1) % _frames.length),
          icon: const Icon(Icons.skip_next, color: kGold),
        ),
        Text('${_idx + 1}/${_frames.length}',
            style: const TextStyle(color: kDim, fontSize: 12)),
      ]),
    ]);
  }

  Widget _btn(String label, IconData icon, VoidCallback? onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: kGold),
      label: Text(label, style: const TextStyle(color: kTxt, fontSize: 13)),
      style: OutlinedButton.styleFrom(
        backgroundColor: kBg2,
        side: BorderSide(color: kGold.withAlpha(100)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
