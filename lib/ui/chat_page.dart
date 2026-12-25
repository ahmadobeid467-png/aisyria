import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ai/chat_client.dart';
import '../state/app_state.dart';
import 'colors.dart';
import 'syria_theme.dart';

const _reasoningSep = '\n\n---\n\n';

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
    final empty = s.messages.isEmpty && s.partial.isEmpty && !s.busy && s.error == null;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        foregroundColor: kInk,
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Aisyria',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kGreen)),
          Text('${s.provider.name} • ${s.model}',
              style: const TextStyle(fontSize: 11, color: kDim)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: s.clear,
            tooltip: 'محادثة جديدة',
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: empty
              ? _welcome()
              : ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  children: items,
                ),
        ),
        _chips(s),
        _input(s),
      ]),
    );
  }

  Widget _welcome() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SyriaStar(size: 88),
            const SizedBox(height: 18),
            const Text('مرحباً',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 6),
            const Text('شو بدك نبرمج اليوم؟',
                style: TextStyle(fontSize: 15, color: kDim)),
            const SizedBox(height: 18),
            const SizedBox(width: 180, child: SyriaRule()),
          ],
        ),
      ),
    );
  }

  Widget _chips(AppState s) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [
          for (final e in kModelPresets.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
              child: ChoiceChip(
                label: Text(e.key),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: s.model == presetModel(s.provider, e.key)
                      ? Colors.white
                      : kInk,
                ),
                selected: s.model == presetModel(s.provider, e.key),
                showCheckmark: false,
                selectedColor: kGreen,
                backgroundColor: kPaper,
                side: const BorderSide(color: kLine),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                onSelected: (_) => s.setModel(presetModel(s.provider, e.key)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _input(AppState s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      color: kBg,
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _ctrl,
            style: const TextStyle(color: kInk, fontSize: 15),
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: 'اكتب رسالتك…',
              hintStyle: const TextStyle(color: kDim),
              filled: true,
              fillColor: kPaper,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: const BorderSide(color: kLine),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: const BorderSide(color: kLine),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: const BorderSide(color: kGreen, width: 1.4),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: s.busy ? null : _send,
          style: IconButton.styleFrom(
            backgroundColor: kGreen,
            foregroundColor: Colors.white,
            disabledBackgroundColor: kLine,
            disabledForegroundColor: kDim,
            minimumSize: const Size(46, 46),
          ),
          icon: const Icon(Icons.send_rounded),
          tooltip: 'إرسال',
        ),
      ]),
    );
  }

  Widget _bubble(bool user, String text) {
    if (user) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints:
              BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          decoration: const BoxDecoration(
            color: kGreenSoft,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: SelectableText(
            text,
            style: const TextStyle(color: kInk, fontSize: 15, height: 1.5),
          ),
        ),
      );
    }
    return _assistant(text);
  }

  Widget _assistant(String text) {
    final idx = text.indexOf(_reasoningSep);
    if (idx >= 0) {
      final reasoning = text.substring(0, idx).trim();
      final answer = text.substring(idx + _reasoningSep.length).trim();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (reasoning.isNotEmpty)
              _ThinkingBlock(reasoning: reasoning),
            if (answer.isNotEmpty)
              SelectableText(
                answer,
                style: const TextStyle(color: kInk, fontSize: 15, height: 1.6),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SelectableText(
        text,
        style: const TextStyle(color: kInk, fontSize: 15, height: 1.6),
      ),
    );
  }

  Widget _err(String e) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kRed.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kRed.withAlpha(120)),
      ),
      child: Text(e, style: const TextStyle(color: kRed, fontSize: 12)),
    );
  }
}

class _ThinkingBlock extends StatefulWidget {
  const _ThinkingBlock({required this.reasoning});
  final String reasoning;
  @override
  State<_ThinkingBlock> createState() => _ThinkingBlockState();
}

class _ThinkingBlockState extends State<_ThinkingBlock> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: kPaper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_open ? Icons.expand_less : Icons.expand_more,
                      size: 18, color: kInkSoft),
                  const SizedBox(width: 6),
                  const Text('تم التفكير',
                      style: TextStyle(
                          fontSize: 12, color: kInkSoft, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: SelectableText(
                widget.reasoning,
                style: const TextStyle(fontSize: 12.5, color: kInkSoft, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}
