import 'package:flutter/material.dart';
import '../../core/responsive.dart';
import '../../models/ai_message.dart';
import '../../services/ai_service.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<AiMessage> _messages = [];
  bool _thinking = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _thinking) return;
    _controller.clear();

    setState(() {
      _messages.add(AiMessage(role: AiRole.user, text: text));
      _thinking = true;
    });
    _scrollToBottom();

    try {
      final reply = await AiService.send(text);
      if (!mounted) return;
      setState(() {
        _messages.add(AiMessage(role: AiRole.assistant, text: reply));
        _thinking = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(AiMessage(
          role: AiRole.assistant,
          text: e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        ));
        _thinking = false;
      });
    }
    _scrollToBottom();
  }

  void _clear() {
    AiService.reset();
    setState(_messages.clear);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!AiService.isConfigured) return _notConfigured(theme, isDark);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Paw Assistant',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              onPressed: _clear,
              icon: const Icon(Icons.refresh),
              tooltip: 'New chat',
            ),
        ],
      ),
      body: MaxWidthContainer(
        maxWidth: 900,
        child: Column(
          children: [
            _disclaimer(theme),
            Expanded(
              child: _messages.isEmpty
                  ? _welcome(theme, isDark)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_thinking ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i >= _messages.length) return _typing(isDark);
                        return _bubble(_messages[i], isDark);
                      },
                    ),
            ),
            _composer(theme, isDark),
          ],
        ),
      ),
    );
  }

  Widget _disclaimer(ThemeData theme) => Container(
        width: double.infinity,
        color: Colors.amber.withAlpha(30),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.info_outline, size: 16, color: Colors.amber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pet questions only. AI guidance is not a substitute for a licensed vet.',
                style: TextStyle(
                    fontSize: 11, color: theme.textTheme.bodySmall?.color),
              ),
            ),
          ],
        ),
      );

  Widget _welcome(ThemeData theme, bool isDark) => ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: Colors.teal.withAlpha(26), shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy_outlined,
                  size: 48, color: Colors.teal),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text('Ask me about your pet',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.titleLarge?.color)),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Health, food, training, grooming and more.',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.textTheme.bodySmall?.color),
            ),
          ),
          const SizedBox(height: 28),
          Text('Try asking',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AiService.suggestions
                .map((s) => ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      backgroundColor: isDark
                          ? Colors.grey[850]
                          : Colors.teal.withAlpha(20),
                      side: BorderSide(color: Colors.teal.withAlpha(60)),
                      onPressed: () => _send(s),
                    ))
                .toList(),
          ),
        ],
      );

  Widget _bubble(AiMessage m, bool isDark) {
    final isUser = m.isUser;
    final bg = m.isError
        ? Colors.red.withAlpha(30)
        : isUser
            ? Colors.teal
            : (isDark ? Colors.grey[850] : Colors.grey[200]);
    final fg = m.isError
        ? Colors.red
        : isUser
            ? Colors.white
            : (isDark ? Colors.white : Colors.black87);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.teal.withAlpha(30),
                child: Icon(
                    m.isError ? Icons.error_outline : Icons.smart_toy_outlined,
                    size: 16,
                    color: m.isError ? Colors.red : Colors.teal),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft:
                        isUser ? const Radius.circular(16) : Radius.zero,
                    bottomRight:
                        isUser ? Radius.zero : const Radius.circular(16),
                  ),
                ),
                child: SelectableText(m.text,
                    style: TextStyle(color: fg, height: 1.45, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typing(bool isDark) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[850] : Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.teal)),
              SizedBox(width: 10),
              Text('Thinking…', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      );

  Widget _composer(ThemeData theme, bool isDark) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: BoxDecoration(
          color: isDark ? theme.colorScheme.surface : Colors.white,
          boxShadow: [
            BoxShadow(
                color: isDark ? Colors.black26 : Colors.grey.withAlpha(26),
                blurRadius: 10,
                offset: const Offset(0, -2)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Ask a pet question…',
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: _thinking ? Colors.grey : Colors.teal,
                child: IconButton(
                  onPressed: _thinking ? null : () => _send(),
                  icon: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _notConfigured(ThemeData theme, bool isDark) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Paw Assistant',
              style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.key_off_outlined,
                      size: 64,
                      color: isDark ? Colors.grey[700] : Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('AI is not configured',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color)),
                  const SizedBox(height: 10),
                  Text(
                    'Add a free Google Gemini API key to enable Paw Assistant.\n\n'
                    'Get a key at aistudio.google.com/apikey, then run:\n\n'
                    'flutter run --dart-define=GEMINI_API_KEY=your_key',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: theme.textTheme.bodySmall?.color, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  Text('See docs/GEMINI_SETUP.md for full steps.',
                      style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodySmall?.color)),
                ],
              ),
            ),
          ),
        ),
      );
}
