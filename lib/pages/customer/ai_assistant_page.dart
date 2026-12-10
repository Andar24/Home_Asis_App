import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/gemini_ai_service.dart';
import '../../state/app_state.dart';

// ---------------------------------------------------------------------------
// Model data pesan chat
// ---------------------------------------------------------------------------
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

// ---------------------------------------------------------------------------
// Halaman utama AI Assistant
// ---------------------------------------------------------------------------
class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final List<ChatMessage> _messages = [
    ChatMessage(
      text: 'Halo! Saya Asisten Home_Asis. 👋\n\n'
          'Saya bisa membantu Anda mendiagnosis masalah rumah tangga dan '
          'menemukan mitra layanan yang tepat. Ceritakan masalah Anda!',
      isUser: false,
    ),
  ];

  // Riwayat yang dikirim ke Gemini (hanya giliran user ↔ model, bukan
  // pesan sambutan awal yang tidak punya pasangan 'model').
  final List<ConversationTurn> _history = [];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend() async {
    final input = _textController.text.trim();
    if (input.isEmpty || _isTyping) return;

    _textController.clear();
    setState(() {
      _messages.add(ChatMessage(text: input, isUser: true));
      _isTyping = true;
    });
    _scrollToBottom();

    // Ambil konteks dari AppState
    final appState = context.read<AppState>();
    final activeCategories = appState.categories
        .where((c) => c.isActive)
        .map((c) => c.name)
        .toList();
    final verifiedWorkers = appState.workers
        .where((w) =>
            w.verificationStatus == VerificationStatus.verified &&
            !w.isBlocked)
        .map((w) => '${w.name} (${w.categoryName})')
        .toList();

    // Kirim ke Gemini
    final reply = await GeminiAiService.sendMessage(
      userMessage: input,
      history: List.unmodifiable(_history),
      activeCategories: activeCategories,
      verifiedWorkerNames: verifiedWorkers,
    );

    if (!mounted) return;

    // Tambah ke history untuk konteks berikutnya (maks. 10 giliran = 20 turn)
    _history.add(ConversationTurn(role: 'user', text: input));
    _history.add(ConversationTurn(role: 'model', text: reply));
    if (_history.length > 20) {
      _history.removeRange(0, _history.length - 20);
    }

    setState(() {
      _isTyping = false;
      _messages.add(ChatMessage(text: reply, isUser: false));
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.support_agent_rounded,
                  color: scheme.primary, size: 24),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Asisten Home_Asis',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  _isTyping ? 'Sedang menjawab...' : 'Online • Siap membantu',
                  style: TextStyle(
                    fontSize: 11,
                    color: _isTyping
                        ? scheme.primary
                        : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Tombol hapus riwayat percakapan
          IconButton(
            tooltip: 'Hapus percakapan',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _isTyping
                ? null
                : () {
                    setState(() {
                      _messages
                        ..clear()
                        ..add(ChatMessage(
                          text:
                              'Percakapan baru dimulai. Ada yang bisa saya bantu?',
                          isUser: false,
                        ));
                      _history.clear();
                    });
                  },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Banner peringatan jika API key belum dikonfigurasi
            if (!GeminiAiService.isConfigured)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                color: Colors.orange.shade50,
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 18, color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI Assistant belum aktif. Isi API Key Gemini di gemini_ai_service.dart.',
                        style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.orange.shade800),
                      ),
                    ),
                  ],
                ),
              ),

            // Daftar pesan
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const _TypingIndicatorBubble();
                  }
                  return _MessageBubble(message: _messages[index]);
                },
              ),
            ),

            _InputArea(
              controller: _textController,
              isTyping: _isTyping,
              onSend: _handleSend,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widget input teks + tombol kirim
// ---------------------------------------------------------------------------
class _InputArea extends StatelessWidget {
  final TextEditingController controller;
  final bool isTyping;
  final VoidCallback onSend;

  const _InputArea({
    required this.controller,
    required this.isTyping,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textCapitalization: TextCapitalization.sentences,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.send,
              onSubmitted: isTyping ? null : (_) => onSend(),
              enabled: !isTyping,
              decoration: InputDecoration(
                hintText: isTyping
                    ? 'Menunggu respons...'
                    : 'Tanyakan tentang masalah rumah Anda...',
                hintStyle:
                    TextStyle(fontSize: 13, color: Colors.grey.shade500),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                filled: true,
                fillColor: isTyping
                    ? Colors.grey.shade100
                    : const Color(0xFFF3F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: isTyping ? 0.4 : 1.0,
            child: Material(
              color: scheme.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: isTyping ? null : onSend,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.send_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Gelembung pesan (user dan AI)
// ---------------------------------------------------------------------------
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? scheme.primary : const Color(0xFFEFEFF4),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Indikator "sedang mengetik" (animasi titik-titik bergerak)
// ---------------------------------------------------------------------------
class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble();

  @override
  State<_TypingIndicatorBubble> createState() =>
      _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFEFEFF4),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final t = (_controller.value - (i * 0.25)) % 1.0;
                final scale =
                    0.6 + 0.4 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade500,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
