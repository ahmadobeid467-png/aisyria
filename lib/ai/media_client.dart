import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class MediaClient {
  static String imageUrl({
    required String prompt,
    String model = 'flux',
    int w = 1024,
    int h = 1024,
    String? imageUrl,
  }) {
    final q = <String, String>{
      'width': '$w',
      'height': '$h',
      'model': model,
      'nologo': 'true',
      'seed': '${Random().nextInt(1 << 30)}',
      if (imageUrl != null) 'image': imageUrl,
    };
    final qs = q.entries
        .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    return 'https://image.pollinations.ai/prompt/${Uri.encodeComponent(prompt)}?$qs';
  }

  static Future<String> upload(Uint8List bytes, String filename) async {
    final req = http.MultipartRequest('POST', Uri.parse('https://0x0.st'))
      ..headers['User-Agent'] = 'Mozilla/5.0'
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final res = await req.send();
    final body = await res.stream.bytesToString();
    if (res.statusCode >= 400) throw Exception('رفع ${res.statusCode}: ${body.trim()}');
    return body.trim();
  }

  static Future<String> _text(String system, String user) async {
    final res = await http.post(
      Uri.parse('https://text.pollinations.ai/openai'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': 'openai',
        'messages': [
          {'role': 'system', 'content': system},
          {'role': 'user', 'content': user},
        ],
      }),
    );
    if (res.statusCode >= 400) throw Exception('نص ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return (j['choices'][0]['message']['content'] as String).trim();
  }

  static Future<String> expandIdea(String idea) => _text(
        'Write ONE vivid English image prompt for this idea. Output only the prompt, no quotes.',
        idea,
      );

  static Future<List<String>> sceneFrames(String idea, {int n = 6}) async {
    final sys = 'You storyboard a short clip. Reply with ONLY a JSON array of $n English image prompts, each a different moment of the same scene. No text outside the array.';
    final raw = await _text(sys, idea);
    try {
      final s = raw.substring(raw.indexOf('['), raw.lastIndexOf(']') + 1);
      final list = jsonDecode(s) as List;
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return raw
          .split('\n')
          .map((l) => l.replaceAll(RegExp(r'^[-*\d.\s]+'), '').trim())
          .where((l) => l.isNotEmpty)
          .take(n)
          .toList();
    }
  }

  static Future<Uint8List> hfVideo(String model, String prompt, String token) async {
    final res = await http.post(
      Uri.parse('https://api-inference.huggingface.co/models/$model'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'inputs': prompt}),
    );
    if (res.statusCode == 503) {
      throw Exception('الموديل يحمّل على HF — أعد المحاولة بعد دقيقة');
    }
    if (res.statusCode >= 400) {
      final b = res.body;
      throw Exception('HF ${res.statusCode}: ${b.length > 200 ? b.substring(0, 200) : b}');
    }
    return res.bodyBytes;
  }
}
