import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/core/ui.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_avatar.dart';
import 'package:rafiqa_quran/widgets/app_chip.dart';

class _ChatMessage {
  const _ChatMessage({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;
}

/// «رفيقتي الذكية»: محادثة نصية مع المعلمة القرآنية الذكية.
/// زر الصوت جاهز في الواجهة، والاستماع الفعلي يأتي مع المرحلة الصوتية.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  static const List<String> _suggestions = <String>[
    'اختبريني في سورة الملك',
    'صححي تلاوتي',
    'خطتي القرآنية',
  ];

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  final List<_ChatMessage> _messages = <_ChatMessage>[
    const _ChatMessage(
      text: 'السلام عليكن ورحمة الله وبركاته.\n'
          'أنا رفيقتك الذكية: اسأليني عن حفظك أو مراجعتك، أو اطلبي منّي اختباراً قصيراً '
          'أو خطة أسبوعية تناسب وقتك.',
      fromUser: false,
    ),
  ];

  bool _sending = false;
  String? _conversationId;
  int _remaining = -1;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final String text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending) {
      return;
    }
    final AppState state = context.read<AppState>();
    setState(() {
      _messages.add(_ChatMessage(text: text, fromUser: true));
      _sending = true;
      if (preset == null) {
        _input.clear();
      }
    });
    _scrollToEnd();

    try {
      final AiChatReply reply = await state.api.aiChat(
        text,
        conversationId: _conversationId,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        if (reply.conversationId.isNotEmpty) {
          _conversationId = reply.conversationId;
        }
        _remaining = reply.dailyLimit > 0 ? reply.remaining : _remaining;
        _messages.add(_ChatMessage(text: reply.reply, fromUser: false));
      });
      _scrollToEnd();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _messages.add(_ChatMessage(text: error.message, fromUser: false));
      });
      _scrollToEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String subtitle = _remaining >= 0
        ? 'رسائل متبقية اليوم: ${formatNumber(_remaining)}'
        : 'معلمة قرآنية ذكية — نصّاً الآن، وصوتاً قريباً';

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        titleSpacing: 8,
        title: Row(
          children: <Widget>[
            const AppAvatar(label: 'ق', size: 36, gold: true),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'رفيقتي الذكية',
                    style: AppTheme.heading(size: 17, color: palette.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(size: 10.5, color: palette.inkMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(child: _messagesView(palette)),
            if (_messages.length <= 2) _suggestionsRow(),
            _composer(palette),
          ],
        ),
      ),
    );
  }

  Widget _messagesView(AppPalette palette) {
    final int extra = _sending ? 1 : 0;
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: _messages.length + extra,
      itemBuilder: (BuildContext context, int index) {
        if (index >= _messages.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'رفيقتي تكتب…',
              style: AppTheme.body(size: 11.5, color: palette.inkMuted),
            ),
          );
        }
        final _ChatMessage message = _messages[index];
        return _bubble(palette, message);
      },
    );
  }

  Widget _bubble(AppPalette palette, _ChatMessage message) {
    final double maxWidth = MediaQuery.of(context).size.width * 0.78;
    final Color background = message.fromUser ? palette.primary : palette.surface;
    final Color foreground = message.fromUser ? palette.primaryOn : palette.ink;
    final BorderRadius radius = message.fromUser
        ? const BorderRadius.only(
            topLeft: Radius.circular(AppRadius.md),
            topRight: Radius.circular(AppRadius.md),
            bottomLeft: Radius.circular(AppRadius.xs),
            bottomRight: Radius.circular(AppRadius.md),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(AppRadius.md),
            topRight: Radius.circular(AppRadius.md),
            bottomLeft: Radius.circular(AppRadius.md),
            bottomRight: Radius.circular(AppRadius.xs),
          );

    return Align(
      alignment: message.fromUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: message.fromUser ? null : Border.all(color: palette.border),
        ),
        child: Text(
          message.text,
          style: AppTheme.body(size: 13.5, color: foreground, height: 1.75),
        ),
      ),
    );
  }

  Widget _suggestionsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final String suggestion in _suggestions)
            AppChip(label: suggestion, onTap: () => _send(suggestion)),
        ],
      ),
    );
  }

  Widget _composer(AppPalette palette) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          GestureDetector(
            onTap: () => showComingSoon(context),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.mic_none, size: 21, color: palette.chipInk),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              style: AppTheme.body(size: 14, color: palette.ink),
              decoration: AppTheme.inputDecoration(context, hint: 'اكتبي سؤالك…'),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sending ? null : () => _send(),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _sending ? palette.primaryMuted : palette.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.send, size: 19, color: palette.primaryOn),
            ),
          ),
        ],
      ),
    );
  }
}
