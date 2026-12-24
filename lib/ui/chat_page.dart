import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ai/chat_client.dart';
import '../state/app_state.dart';
import 'colors.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  void _send() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    _ctrl.clear();
    context.read<AppState>().send(t);
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    _jump();
    final items = <Widget>[
      for (final m in s.messages) _bubble(m.role == 'user', m.text),
      if (s.partial.isNotEmpty) _bubble(false, s.partial),
      if (s.busy && s.partial.isEmpty) _bubble(false, '…'),
      if (s.error != null) _err(s.error!),
    ];
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg2,
        foregroundColor: kGold,
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Aisyria', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text('${s.provider.name} • ${s.model}',
              style: const TextStyle(fontSize: 11, color: kDim)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.delete_outline), onPressed: s.clear),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(12),
            children: items.isEmpty
                ? const [
                    Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: Text('اسأل أي شي', style: TextStyle(color: kDim)),
                      ),
                    )
                  ]
                : items,
          ),
        ),
        _chips(s),
        _input(s),
      ]),
    );
  }

  Widget _chips(AppState s) {
    return Container(
      height: 42,
      color: kBg,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          for (final e in kModelPresets.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
              child: ChoiceChip(
                label: Text(e.key,
                    style: TextStyle(
                        fontSize: 11, color: s.model == presetModel(s.provider, e.key) ? kBg : kTxt)),
                selected: s.model == presetModel(s.provider, e.key),
                selectedColor: kGold,
                backgroundColor: kBg2,
                onSelected: (_) => s.setModel(presetModel(s.provider, e.key)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _input(AppState s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      color: kBg2,
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _ctrl,
            style: const TextStyle(color: kTxt),
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: 'اكتب رسالتك…',
              hintStyle: const TextStyle(color: kDim),
              filled: true,
              fillColor: kBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: s.busy ? null : _send,
          style: IconButton.styleFrom(backgroundColor: kGold, foregroundColor: kBg),
          icon: const Icon(Icons.send_rounded),
        ),
      ]),
    );
  }

  Widget _bubble(bool user, String text) {
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(
          color: user ? const Color(0xFF0F4B36) : const Color(0xFFF5EFD8),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(user ? 16 : 4),
            bottomRight: Radius.circular(user ? 4 : 16),
          ),
          border: Border.all(color: kGold.withAlpha(user ? 90 : 140)),
        ),
        child: SelectableText(
          text,
          style: TextStyle(
            color: user ? kTxt : const Color(0xFF0A3B2A),
            fontSize: 15,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _err(String e) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFC8102E).withAlpha(40),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8102E)),
      ),
      child: Text(e, style: const TextStyle(color: Color(0xFFFFD7DC), fontSize: 12)),
    );
  }
}
