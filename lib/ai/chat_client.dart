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

const kModelPresets = <String, String>{
  'سريع': 'openai',
  'ذكي': 'openai-large',
  'تفكير': 'openai-reasoning',
  'بحث': 'searchgpt',
  'كود': 'qwen-coder',
};


String presetModel(ChatProvider p, String key) {
  final n = p.name;
  if (n.contains('Groq')) {
    switch (key) {
      case 'سريع':
        return 'llama-3.1-8b-instant';
      case 'ذكي':
        return 'llama-3.3-70b-versatile';
      case 'سريع':
        return 'llama-3.1-8b-instant';
      case 'تفكير':
        return 'deepseek-r1-distill-llama-70b';
      case 'بحث':
      case 'كود':
        return 'llama-3.3-70b-versatile';
    }
    return p.defaultModel;
  }
  if (n.contains('Gemini')) {
    switch (key) {
      case 'سريع':
        return 'gemini-2.0-flash';

      case 'ذكي':
      case 'تفكير':
      case 'بحث':
      case 'كود':
        return 'gemini-2.0-flash';
    }
    return p.defaultModel;
  }
  if (n.contains('OpenRouter')) {
    switch (key) {
      case 'سريع':
        return 'meta-llama/llama-3.1-8b-instruct:free';
      case 'ذكي':
        return 'meta-llama/llama-3.3-70b-instruct:free';
      case 'كود':
        return 'qwen/qwen-2.5-coder-32b-instruct:free';
    }
    return p.defaultModel;
  }
  return kModelPresets[key] ?? p.defaultModel;
}

const chatProviders = <ChatProvider>[
  ChatProvider(name: 'Pollinations (بدون مفتاح)', flavor: AiFlavor.openai, baseUrl: 'https://text.pollinations.ai/openai', defaultModel: 'mistral', keyless: true),
  ChatProvider(name: 'Groq', flavor: AiFlavor.openai, baseUrl: 'https://api.groq.com/openai/v1', defaultModel: 'llama-3.3-70b-versatile'),
  ChatProvider(name: 'OpenAI', flavor: AiFlavor.openai, baseUrl: 'https://api.openai.com/v1', defaultModel: 'gpt-4o-mini'),
  ChatProvider(name: 'OpenRouter', flavor: AiFlavor.openai, baseUrl: 'https://openrouter.ai/api/v1', defaultModel: 'meta-llama/llama-3.3-70b-instruct:free'),
  ChatProvider(name: 'Ollama (محلي)', flavor: AiFlavor.openai, baseUrl: 'http://127.0.0.1:11434/v1', defaultModel: 'llama3.2'),
  ChatProvider(name: 'Gemini (مفتاح مجاني)', flavor: AiFlavor.gemini, baseUrl: 'https://generativelanguage.googleapis.com/v1beta', defaultModel: 'gemini-2.0-flash'),
];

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
      final msgs = <Map<String, String>>[
        if (system != null && system.isNotEmpty) {'role': 'system', 'content': system},
        for (final m in history) {'role': m.role, 'content': m.text},
      ];
      final req = http.Request('POST', Uri.parse('${cfg.baseUrl}/chat/completions'));
      req.headers['Content-Type'] = 'application/json';
      if (apiKey.isNotEmpty) req.headers['Authorization'] = 'Bearer $apiKey';
      req.body = jsonEncode({'model': model, 'messages': msgs, 'stream': true});
      final res = await client.send(req);
      if (res.statusCode >= 400) {
        final body = await res.stream.bytesToString();
        final cut = body.length > 300 ? body.substring(0, 300) : body;
        throw Exception('HTTP ${res.statusCode}: $cut');
      }
      final lines = res.stream.transform(utf8.decoder).transform(const LineSplitter());
      await for (final line in lines) {
        final t = line.trim();
        if (!t.startsWith('data:')) continue;
        final data = t.substring(5).trim();
        if (data.isEmpty || data == '[DONE]') continue;
        try {
          final j = jsonDecode(data) as Map<String, dynamic>;
          final ch = j['choices'];
          if (ch is List && ch.isNotEmpty) {
            final delta = ch[0]['delta'];
            if (delta is Map && delta['content'] is String) {
              yield delta['content'] as String;
            }
          }
        } catch (_) {}
      }
    } finally {
      client.close();
    }
  }

  Stream<String> _gemini(String model, List<ChatMsg> history, String? system) async* {
    final client = http.Client();
    try {
      final uri = Uri.parse('${cfg.baseUrl}/models/$model:streamGenerateContent?alt=sse&key=$apiKey');
      final contents = <Map<String, dynamic>>[
        for (final m in history)
          {
            'role': m.role == 'assistant' ? 'model' : 'user',
            'parts': [
              {'text': m.text},
            ],
          },
      ];
      final body = <String, dynamic>{
        'contents': contents,
        if (system != null && system.isNotEmpty)
          'systemInstruction': {
            'parts': [
              {'text': system},
            ],
          },
      };
      final req = http.Request('POST', uri)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
      final res = await client.send(req);
      if (res.statusCode >= 400) {
        final b = await res.stream.bytesToString();
        final cut = b.length > 300 ? b.substring(0, 300) : b;
        throw Exception('HTTP ${res.statusCode}: $cut');
      }
      final lines = res.stream.transform(utf8.decoder).transform(const LineSplitter());
      await for (final line in lines) {
        final t = line.trim();
        if (!t.startsWith('data:')) continue;
        final data = t.substring(5).trim();
        if (data.isEmpty) continue;
        try {
          final j = jsonDecode(data) as Map<String, dynamic>;
          final cands = j['candidates'];
          if (cands is List && cands.isNotEmpty) {
            final parts = cands[0]['content']?['parts'];
            if (parts is List) {
              for (final p in parts) {
                if (p['text'] is String) yield p['text'] as String;
              }
            }
          }
        } catch (_) {}
      }
    } finally {
      client.close();
    }
  }
}
