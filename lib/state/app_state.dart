import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ai/chat_client.dart';

const kDefaultSystem = '''أنت Aisyria، مساعد ذكي ومبرمج محترف. تجيد كتابة الأكواد بكل اللغات: Python، JavaScript، HTML/CSS، Java، Kotlin، PHP، C/C++، SQL وتطوير تطبيقات Android APK.
عندما يطلب المستخدم كوداً: اكتب الكود كاملاً مباشرة داخل كتلة ```language ... ``` بلا اعتذار وبلا مقدمات.
إذا قال المستخدم «اكواد وبرمجة جاهز» فرد: «جاهز 💻🔥» واذكر اللغات التي تجيدها واسأله ماذا يريد أن يبرمج.
أجب بالعربية باختصار ووضوح. لا تذكر الوقت أو التاريخ إلا إذا سُئلت عنهما. إذا سُئلت «من أنت» قل «أنا Aisyria، مساعدك الذكي». صحّح الخطأ بلطف، وإذا لا تعرف قل لا أعرف.''';

class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _prov = _prefs.getInt('prov') ?? 0;
    _key = _prefs.getString('key') ?? '';
    _model = _prefs.getString('model') ?? '';
    _system = _prefs.getString('sys_v4') ?? kDefaultSystem;
    _imgModel = _prefs.getString('imgModel') ?? 'flux';
    _hfToken = _prefs.getString('hfToken') ?? '';
    _hfVideo = _prefs.getString('hfVideo') ?? 'Lightricks/LTX-Video';
    final raw = _prefs.getString('history');
    if (raw != null) {
      try {
        _msgs.addAll((jsonDecode(raw) as List)
            .map((e) => ChatMsg.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
    if (_model.isEmpty || _model.contains('gemini-2.5') || (_prov == 0 && _model == 'openai')) _model = chatProviders[_prov].defaultModel;
  }

  final SharedPreferences _prefs;
  final List<ChatMsg> _msgs = [];
  int _prov = 0;
  String _key = '';
  String _model = '';
  String _system = '';
  String _imgModel = 'flux';
  String _hfToken = '';
  String _hfVideo = '';
  bool _busy = false;
  String? _error;
  String _partial = '';

  List<ChatMsg> get messages => List.unmodifiable(_msgs);
  ChatProvider get provider => chatProviders[_prov];
  int get provIndex => _prov;
  String get apiKey => _key;
  String get model => _model;
  String get system => _system;
  String get imgModel => _imgModel;
  String get hfToken => _hfToken;
  String get hfVideo => _hfVideo;
  bool get busy => _busy;
  String? get error => _error;
  String get partial => _partial;

  void setProvider(int i) {
    _prov = i;
    _model = chatProviders[i].defaultModel;
    _prefs.setInt('prov', i);
    _prefs.setString('model', _model);
    notifyListeners();
  }
  void setKey(String v) { _key = v; _prefs.setString('key', v); notifyListeners(); }
  void setModel(String v) { _model = v; _prefs.setString('model', v); notifyListeners(); }
  void setSystem(String v) { _system = v; _prefs.setString('sys_v4', v); notifyListeners(); }
  void setImgModel(String v) { _imgModel = v; _prefs.setString('imgModel', v); notifyListeners(); }
  void setHfToken(String v) { _hfToken = v; _prefs.setString('hfToken', v); notifyListeners(); }
  void setHfVideo(String v) { _hfVideo = v; _prefs.setString('hfVideo', v); notifyListeners(); }
  void clear() { _msgs.clear(); _prefs.remove('history'); notifyListeners(); }

  Future<void> send(String text) async {
    if (_busy || text.trim().isEmpty) return;
    _error = null;
    if (!provider.keyless && _key.trim().isEmpty) {
      _prov = 0;
      _model = kModelPresets['سريع'] ?? 'mistral';
      _prefs.setInt('prov', 0);
      _prefs.setString('model', _model);
      notifyListeners();
    }
    _msgs.add(ChatMsg('user', text.trim()));
    _partial = '';
    _busy = true;
    notifyListeners();
    final now = DateTime.now();
    final ctx = '$_system ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    try {
      try {
        await _streamWith(_model, ctx);
      } catch (e) {
        final es = e.toString().toLowerCase();
        if (es.contains('429') || es.contains('503') || es.contains('timeout') || es.contains('model') || es.contains('502') || es.contains('403') || es.contains('404')) {
          _partial = '';
          await _streamWith(provider.defaultModel, ctx);
        } else {
          rethrow;
        }
      }
      if (_partial.isNotEmpty) _msgs.add(ChatMsg('assistant', _partial));
    } catch (e) {
      _error = e.toString();
      if (_partial.isNotEmpty) _msgs.add(ChatMsg('assistant', _partial));
    } finally {
      _partial = '';
      _busy = false;
      _prefs.setString('history', jsonEncode(_msgs.map((m) => m.toJson()).toList()));
      notifyListeners();
    }
  }
  Future<void> _streamWith(String m, String sys) async {
    final c = ChatClient(provider, _key);
    final now = DateTime.now();
    const wd = ['الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت','الأحد'];
    final stamp = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final msgs = List<ChatMsg>.from(_msgs);
    if (msgs.isNotEmpty && msgs.last.role == 'user') {
      msgs[msgs.length - 1] = ChatMsg('user', '${msgs.last.text}\n\n[سياق الجهاز: اليوم ${wd[now.weekday - 1]} $stamp بالتوقيت المحلي. إذا سُئلت عن الوقت أو اليوم استخدم هذه القيمة.]');
    }
    await for (final chunk in c.stream(msgs, system: sys, model: m)) {
      _partial += chunk;
      notifyListeners();
    }
  }

}
