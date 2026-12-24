import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ai/chat_client.dart';
import '../state/app_state.dart';
import 'colors.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _key, _model, _sys, _img, _hf, _hfv;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _key = TextEditingController(text: s.apiKey);
    _model = TextEditingController(text: s.model);
    _sys = TextEditingController(text: s.system);
    _img = TextEditingController(text: s.imgModel);
    _hf = TextEditingController(text: s.hfToken);
    _hfv = TextEditingController(text: s.hfVideo);
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    _sys.dispose();
    _img.dispose();
    _hf.dispose();
    _hfv.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg2, foregroundColor: kGold, title: const Text('الإعدادات')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        _card('مزود المحادثة', Column(children: [
          for (var i = 0; i < chatProviders.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              onTap: () {
                s.setProvider(i);
                _model.text = chatProviders[i].defaultModel;
              },
              title: Text(chatProviders[i].name,
                  style: const TextStyle(color: kTxt, fontSize: 14)),
              subtitle: Text(
                chatProviders[i].keyless ? 'بدون مفتاح' : chatProviders[i].defaultModel,
                style: const TextStyle(color: kDim, fontSize: 11),
              ),
              trailing: Icon(Icons.check_circle,
                  color: i == s.provIndex ? kGold : Colors.transparent),
            ),
        ])),
        _card('مفتاح المحادثة', _field(_key, 'اتركه فارغاً لـ Pollinations', obscure: true, onChanged: s.setKey)),
        _card('موديل المحادثة', _field(_model, 'اسم الموديل', onChanged: s.setModel)),
        _card('توجيه النظام', _field(_sys, 'أنت مساعد عربي…', maxLines: 3, onChanged: s.setSystem)),
        _card('موديل الصور', _field(_img, 'flux أو turbo', onChanged: s.setImgModel)),
        _card('توكن Hugging Face (للفيديو الحقيقي)', _field(_hf, 'hf_…', obscure: true, onChanged: s.setHfToken)),
        _card('موديل الفيديو HF', _field(_hfv, 'Lightricks/LTX-Video', onChanged: s.setHfVideo)),
      ]),
    );
  }

  Widget _card(String title, Widget child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kBg2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kGold.withAlpha(120)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(color: kGold, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        child,
      ]),
    );
  }

  Widget _field(TextEditingController c, String hint,
      {bool obscure = false,
      int maxLines = 1,
      required ValueChanged<String> onChanged}) {
    return TextField(
      controller: c,
      obscureText: obscure,
      maxLines: obscure ? 1 : maxLines,
      onChanged: onChanged,
      style: const TextStyle(color: kTxt, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: kDim, fontSize: 13),
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
