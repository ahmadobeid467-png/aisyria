import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../ai/media_client.dart';
import '../state/app_state.dart';
import 'colors.dart';

class ImagePage extends StatefulWidget {
  const ImagePage({super.key});
  @override
  State<ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends State<ImagePage> {
  final _ctrl = TextEditingController();
  String? _url;
  Uint8List? _picked;
  String? _pickedName;
  bool _busy = false;
  bool _idea = false;
  String? _err;
  String _usedPrompt = '';
  int _w = 1024, _h = 1024;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (f == null) return;
    final b = await f.readAsBytes();
    setState(() {
      _picked = b;
      _pickedName = f.name;
    });
  }

  Future<void> _go() async {
    if (_busy || _ctrl.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _err = null;
      _url = null;
    });
    try {
      final s = context.read<AppState>();
      var p = _ctrl.text.trim();
      String? img;
      if (_picked != null) {
        img = await MediaClient.upload(_picked!, _pickedName ?? 'img.png');
      } else if (_idea) {
        p = await MediaClient.expandIdea(p);
      }
      final u = MediaClient.imageUrl(
        prompt: p,
        model: img != null ? 'kontext' : s.imgModel,
        w: _w,
        h: _h,
        imageUrl: img,
      );
      setState(() {
        _url = u;
        _usedPrompt = p;
      });
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg2, foregroundColor: kGold, title: const Text('صور')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (_url != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: _w / _h,
              child: Image.network(
                _url!,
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
                errorBuilder: (c, e, st) => Container(
                  color: kBg2,
                  child: const Center(child: Icon(Icons.broken_image, color: kDim)),
                ),
              ),
            ),
          )
        else
          Container(
            height: 240,
            decoration: BoxDecoration(
              color: kBg2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kGold.withAlpha(80)),
            ),
            child: Center(
              child: Text(_busy ? '…' : 'لا صورة بعد', style: const TextStyle(color: kDim)),
            ),
          ),
        if (_usedPrompt.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('البرومبت: $_usedPrompt',
                style: const TextStyle(color: kDim, fontSize: 11)),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _ctrl,
          maxLines: 3,
          style: const TextStyle(color: kTxt),
          decoration: InputDecoration(
            hintText: 'صف الصورة… أو اكتب فكرة',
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
          Expanded(child: _btn('توليد', Icons.auto_awesome, _busy ? null : _go)),
          const SizedBox(width: 8),
          Expanded(
            child: _btn(
              _picked == null ? 'اختر صورة للتعديل' : 'صورة للتعديل ✓',
              Icons.edit,
              _pick,
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in ['flux', 'turbo'])
            ChoiceChip(
              label: Text(m,
                  style: TextStyle(color: s.imgModel == m ? kBg : kTxt, fontSize: 12)),
              selected: s.imgModel == m,
              selectedColor: kGold,
              backgroundColor: kBg2,
              onSelected: (_) => s.setImgModel(m),
            ),
          ChoiceChip(
            label: Text('فكرة → برومبت',
                style: TextStyle(color: _idea ? kBg : kTxt, fontSize: 12)),
            selected: _idea,
            selectedColor: kGold,
            backgroundColor: kBg2,
            onSelected: (v) => setState(() => _idea = v),
          ),
          for (final sz in [const [1024, 1024], const [768, 1024], const [1024, 768]])
            ChoiceChip(
              label: Text('${sz[0]}×${sz[1]}',
                  style: TextStyle(
                      color: _w == sz[0] && _h == sz[1] ? kBg : kTxt, fontSize: 11)),
              selected: _w == sz[0] && _h == sz[1],
              selectedColor: kGold,
              backgroundColor: kBg2,
              onSelected: (_) => setState(() {
                _w = sz[0];
                _h = sz[1];
              }),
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
