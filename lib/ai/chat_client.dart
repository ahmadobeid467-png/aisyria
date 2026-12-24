import 'dart:convert';
import 'package:http/http.dart' as http;

enum AiFlavor { openai, gemini }

class ChatProvider {
  final String name;
  final AiFlavor flavor;
  final String baseUrl;
  final String defaultModel;
  final bool keyless;
  const ChatProvider({
    required this.name,
    required this.flavor,
    required this.baseUrl,
    required this.defaultModel,
    this.keyless = false,
  });
}

const chatProviders = <ChatProvider>[
  ChatProvider(name: 'Pollinations (بدون مفتاح)', flavor: AiFlavor.openai, baseUrl: 'https://text.pollinations.ai/openai', defaultModel: 'openai-fast', keyless: true),
  ChatProvider(name: 'Groq (سريع جداً)', flavor: AiFlavor.openai, baseUrl: 'https://api.groq.com/openai/v1', defaultModel: 'llama-3.1-8b-instant'),
  ChatProvider(name: 'OpenAI', flavor: AiFlavor.openai, baseUrl: 'https://api.openai.com/v1', defaultModel: 'gpt-4o-mini'),
  ChatProvider(name: 'OpenRouter', flavor: AiFlavor.openai, baseUrl: 'https://openrouter.ai/api/v1', defaultModel: 'meta-llama/llama-3.3-70b-instruct:free'),
  ChatProvider(name: 'Ollama (محلي)', flavor: AiFlavor.openai, baseUrl: 'http://127.0.0.1:11434/v1', defaultModel: 'llama3.2'),
  ChatProvider(name: 'Gemini (مفتاح مجاني)', flavor: AiFlavor.gemini, baseUrl: 'https://generativelanguage.googleapis.com/v1beta', defaultModel: 'gemini-2.0-flash'),
  ChatProvider(name: 'GitHub Models (بدون حجب)', flavor: AiFlavor.openai, baseUrl: 'https://models.github.ai/inference', defaultModel: 'openai/gpt-4o-mini'),
];

const kModelPresets = <String, String>{
  'سريع': 'openai-fast',
  'ذكي': 'openai-fast',
  'تفكير': 'openai-fast',
  'بحث': 'openai-fast',
  'كود': 'openai-fast',
};

String presetModel(ChatProvider p, String key) {
  final n = p.name;
  if (p.keyless) return 'openai-fast';
  if (n.contains('GitHub')) {
    switch (key) {
      case 'سريع': return 'openai/gpt-4o-mini';
      case 'ذكي': return 'openai/gpt-4o';
      case 'تفكير': return 'deepseek/DeepSeek-R1';
      case 'بحث': return 'openai/gpt-4o';
      case 'كود': return 'openai/gpt-4o';
    }
    return p.defaultModel;
  }
  if (n.contains('Groq')) {
    switch (key) {
      case 'سريع': return 'llama-3.1-8b-instant';
      case 'ذكي': return 'llama-3.3-70b-versatile';
      case 'تفكير': return 'deepseek-r1-distill-llama-70b';
      case 'بحث':
      case 'كود': return 'llama-3.3-70b-versatile';
    }
    return p.defaultModel;
  }
  if (n.contains('Gemini')) return 'gemini-2.0-flash';
  if (n.contains('OpenRouter')) {
    switch (key) {
      case 'سريع': return 'meta-llama/llama-3.1-8b-instruct:free';
      case 'ذكي': return 'meta-llama/llama-3.3-70b-instruct:free';
      case 'كود': return 'qwen/qwen-2.5-coder-32b-instruct:free';
      case 'تفكير': return 'deepseek/deepseek-r1:free';
      case 'بحث': return 'meta-llama/llama-3.3-70b-instruct:free';
    }
    return p.defaultModel;
  }
  if (n.contains('OpenAI')) {
    switch (key) {
      case 'سريع': return 'gpt-4o-mini';
      case 'ذكي':
      case 'تفكير':
      case 'بحث':
      case 'كود': return 'gpt-4o';
    }
    return p.defaultModel;
  }
  return kModelPresets[key] ?? p.defaultModel;
}

class ChatMsg {
  final String role;
  final String text;
  const ChatMsg(this.role, this.text);
  Map<String, dynamic> toJson() => {'role': role, 'text': text};
  factory ChatMsg.fromJson(Map<String, dynamic> j) =>
      ChatMsg(j['role'] as String, j['text'] as String);
}

class ChatClient {
  ChatClient(this.cfg, this.apiKey);
  final ChatProvider cfg;
  final String apiKey;

  Stream<String> stream(List<ChatMsg> history, {String? system, String? model}) async* {
    final m = (model == null || model.isEmpty) ? cfg.defaultModel : model;
    if (cfg.flavor == AiFlavor.gemini) {
      yield* _gemini(m, history, system);
    } else {
      yield* _openai(m, history, system);
    }
  }

  Stream<String> _openai(String model, List<ChatMsg> history, String? system) async* {
    final client = http.Client();
    try {
      final isGitHub = cfg.name.contains('GitHub');
      final msgs = <Map<String, String>>[
        if (system != null && system.isNotEmpty) {'role': 'system', 'content': system},
        for (final m in history) {'role': m.role, 'content': m.text},
      ];

      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (!cfg.keyless && apiKey.isNotEmpty) 'Authorization': 'Bearer $apiKey',
        if (isGitHub) 'Accept': 'application/vnd.github+json',
        if (isGitHub) 'X-GitHub-Api-Version': '2022-11-28',
      };

      final body = jsonEncode({
        'model': model,
        'messages': msgs,
        'stream': !isGitHub,
        if (!isGitHub) 'temperature': 0.7,
      });

      final req = http.Request('POST', Uri.parse('${cfg.baseUrl}/chat/completions'))
        ..headers.addAll(headers)
        ..body = body;

      final resp = await client.send(req);

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        final err = await resp.stream.bytesToString();
        yield '⚠️ خطأ ${resp.statusCode}: ${_short(err)}';
        return;
      }

      if (isGitHub) {
        final raw = await resp.stream.bytesToString();
        final j = jsonDecode(raw) as Map<String, dynamic>;
        final choices = j['choices'] as List?;
        final content = (choices != null && choices.isNotEmpty)
            ? (choices.first['message']?['content'] as String? ?? '')
            : '';
        if (content.isNotEmpty) yield content;
        return;
      }

      String buffer = '';
      await for (final chunk in resp.stream.transform(utf8.decoder)) {
        buffer += chunk;
        final lines = buffer.split('\n');
        buffer = lines.removeLast();
        for (final line in lines) {
          final t = line.trim();
          if (!t.startsWith('data:')) continue;
          final data = t.substring(5).trim();
          if (data.isEmpty || data == '[DONE]') continue;
          try {
            final j = jsonDecode(data) as Map<String, dynamic>;
            final delta = j['choices']?[0]?['delta']?['content'];
            if (delta is String && delta.isNotEmpty) yield delta;
          } catch (_) {}
        }
      }
    } finally {
      client.close();
    }
  }

  Stream<String> _gemini(String model, List<ChatMsg> history, String? system) async* {
    final client = http.Client();
    try {
      final contents = <Map<String, dynamic>>[
        for (final m in history)
          {
            'role': m.role == 'assistant' ? 'model' : 'user',
            'parts': [{'text': m.text}],
          },
      ];

      final body = jsonEncode({
        'contents': contents,
        if (system != null && system.isNotEmpty)
          'systemInstruction': {'parts': [{'text': system}]},
        'generationConfig': {'temperature': 0.7},
      });

      final uri = Uri.parse(
        '${cfg.baseUrl}/models/$model:streamGenerateContent?alt=sse&key=$apiKey',
      );
      final req = http.Request('POST', uri)
        ..headers['Content-Type'] = 'application/json'
        ..body = body;

      final resp = await client.send(req);

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        final err = await resp.stream.bytesToString();
        yield '⚠️ خطأ ${resp.statusCode}: ${_short(err)}';
        return;
      }

      String buffer = '';
      await for (final chunk in resp.stream.transform(utf8.decoder)) {
        buffer += chunk;
        final lines = buffer.split('\n');
        buffer = lines.removeLast();
        for (final line in lines) {
          final t = line.trim();
          if (!t.startsWith('data:')) continue;
          final data = t.substring(5).trim();
          if (data.isEmpty || data == '[DONE]') continue;
          try {
            final j = jsonDecode(data) as Map<String, dynamic>;
            final parts = j['candidates']?[0]?['content']?['parts'] as List?;
            if (parts == null) continue;
            for (final p in parts) {
              final txt = p['text'];
              if (txt is String && txt.isNotEmpty) yield txt;
            }
          } catch (_) {}
        }
      }
    } finally {
      client.close();
    }
  }
}

String _short(String s) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length > 300 ? '${t.substring(0, 300)}…' : t;
}
