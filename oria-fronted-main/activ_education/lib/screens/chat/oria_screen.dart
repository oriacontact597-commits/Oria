import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_service.dart';
import '../../services/voice_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_routes.dart';
import '../../widgets/journey_ui.dart';
import '../../widgets/markdown_text.dart';

/// ORIA Chat — assistant IA.
class OriaScreen extends StatefulWidget {
  final String? initialPrompt;
  const OriaScreen({super.key, this.initialPrompt});

  @override
  State<OriaScreen> createState() => _OriaScreenState();
}

class _OriaScreenState extends State<OriaScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_Message> _messages = [];
  String? _sessionId;
  bool _sending = false;
  bool _loadingHistory = true;
  bool _hasUserInput = false;
  bool _voiceBusy = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasUserInput) {
        setState(() => _hasUserInput = has);
      }
    });
    _restoreConversation();
  }

  Future<void> _restoreConversation() async {
    try {
      final response = await ApiService().getSessionOria();
      if (!mounted) return;
      _sessionId = response['sessionId'] as String?;
      final history = response['historique'];
      if (history is List) {
        for (final entry in history.whereType<Map<String, dynamic>>()) {
          final text = entry['contenu'];
          if (text is String && text.isNotEmpty) {
            _messages.add(_Message(
              role: entry['role'] == 'user' ? _Role.user : _Role.oria,
              text: text,
            ));
          }
        }
      }
    } catch (_) {
      // Un historique indisponible ne bloque pas l’envoi de nouveaux messages.
    }
    if (!mounted) return;
    setState(() => _loadingHistory = false);
    _scrollToBottom();
    final prompt = widget.initialPrompt;
    if (prompt != null &&
        prompt.trim().isNotEmpty &&
        _controller.text.isEmpty) {
      _controller.text = prompt;
      await _send();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending || _loadingHistory) return;
    if (text.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ton message dépasse 2 000 caractères.')),
      );
      return;
    }
    setState(() {
      _messages.add(_Message(role: _Role.user, text: text));
      _sending = true;
    });
    _controller.clear();
    HapticFeedback.selectionClick();
    _scrollToBottom();

    try {
      final api = ApiService();
      final res = await api.envoyerMessageOria(text, sessionId: _sessionId);
      final reply = (res['reponse'] ??
          res['message'] ??
          res['content'] ??
          res['reply'] ??
          'Pas de réponse') as String;
      _sessionId = (res['sessionId'] ?? _sessionId) as String?;
      if (!mounted) return;
      setState(() {
        _messages.add(
          _Message(
            role: _Role.oria,
            text: reply,
            suggestions: _extractFollowups(res),
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      if (_controller.text.isEmpty) _controller.text = text;
      setState(() {
        _messages.add(
          _Message(
            role: _Role.oria,
            text: ApiService().handleError(e),
            isError: true,
          ),
        );
        _sending = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _dictate() async {
    if (_voiceBusy || _sending) return;
    setState(() => _voiceBusy = true);
    final voice = VoiceService();
    try {
      final text = await voice.startListening();
      if (!mounted) return;
      if (text.trim().isNotEmpty) {
        _controller.text = '${_controller.text.trim()} ${text.trim()}'.trim();
        _controller.selection =
            TextSelection.collapsed(offset: _controller.text.length);
      } else if (voice.lastError.isNotEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(voice.lastError)));
      }
    } finally {
      if (mounted) setState(() => _voiceBusy = false);
    }
  }

  Future<void> _speakReply(String text) async {
    await VoiceService().speak(text);
  }

  List<String> _extractFollowups(Map<String, dynamic> res) {
    final raw = res['suggestions'] ?? res['followups'] ?? res['propositions'];
    if (raw is List) {
      return raw.map((e) => e.toString()).take(3).toList();
    }
    return const [];
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 200,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: journeyBackground,
      appBar: AppBar(
        backgroundColor: journeyBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gradientStart, AppColors.gradientEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child:
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text('ORIA', style: AppTextStyles.headingMedium),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mon suivi ORIA',
            icon: const Icon(Icons.explore_outlined, color: AppColors.textDark),
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.suiviLycee,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                Expanded(
                  child: _loadingHistory
                      ? const Center(child: CircularProgressIndicator())
                      : _messages.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.md),
                              itemCount: _messages.length + (_sending ? 1 : 0),
                              itemBuilder: (_, i) => i == _messages.length
                                  ? _buildTypingIndicator()
                                  : _buildMessageBubble(_messages[i]),
                            ),
                ),
                _buildInputBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    const suggestions = [
      (
        'Faire le point',
        'Aide-moi à faire le point sur ma journée et à choisir mon prochain pas.'
      ),
      (
        'Préparer une révision',
        'Aide-moi à préparer une séance de révision de 20 minutes.'
      ),
      (
        'Parler de mon objectif',
        'Aide-moi à avancer vers mon métier souhaité.'
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
      child: JourneySurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 58,
                height: 58,
                child: CustomPaint(painter: _OriaLogoPainter())),
            const SizedBox(height: 15),
            const JourneyHeading('On fait le point ?',
                subtitle:
                    'Parle-moi de ta journée, de tes révisions ou de ton projet.'),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final (label, prompt) in suggestions)
                ActionChip(
                  label: Text(label),
                  onPressed: () {
                    _controller.text = prompt;
                    _send();
                  },
                ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(_Message msg) {
    final isUser = msg.role == _Role.user;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            const _OriaAvatar(),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.messageBubbleUser
                        : (msg.isError
                            ? AppColors.error.withOpacity(0.10)
                            : AppColors.messageBubbleAI),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(AppSpacing.radiusLg),
                      topRight: const Radius.circular(AppSpacing.radiusLg),
                      bottomLeft:
                          Radius.circular(isUser ? AppSpacing.radiusLg : 6),
                      bottomRight:
                          Radius.circular(isUser ? 6 : AppSpacing.radiusLg),
                    ),
                  ),
                  child: (isUser || msg.isError)
                      ? Text(
                          msg.text,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isUser ? Colors.white : AppColors.error,
                            height: 1.4,
                          ),
                        )
                      : MarkdownText(
                          msg.text,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textDark,
                            height: 1.4,
                          ),
                        ),
                ),
                if (!isUser && !msg.isError)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Écouter la réponse',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _speakReply(msg.text),
                      icon: const Icon(Icons.volume_up_rounded,
                          size: 18, color: AppColors.primary),
                    ),
                  ),
                if (!isUser && msg.suggestions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: msg.suggestions
                        .map((s) => GestureDetector(
                              onTap: () {
                                _controller.text = s;
                                _send();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(14),
                                  border:
                                      Border.all(color: AppColors.borderSubtle),
                                ),
                                child: Text(
                                  s,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: AppSpacing.sm),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.person, color: Colors.white, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          const _OriaAvatar(),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.messageBubbleAI,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: const _AnimatedDots(),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                style: AppTextStyles.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Demande à ORIA…',
                  hintStyle: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.textLight),
                  border: InputBorder.none,
                  isCollapsed: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              tooltip: _voiceBusy ? 'Écoute en cours' : 'Dicter un message',
              onPressed: _sending
                  ? null
                  : _voiceBusy
                      ? () => VoiceService().stopListening()
                      : _dictate,
              icon: Icon(
                  _voiceBusy
                      ? Icons.graphic_eq_rounded
                      : Icons.mic_none_rounded,
                  color: _voiceBusy ? AppColors.error : AppColors.primary),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color:
                    _hasUserInput ? AppColors.primary : AppColors.borderSubtle,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: _hasUserInput && !_sending && !_loadingHistory
                    ? _send
                    : null,
                icon: const Icon(
                  Icons.arrow_upward,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Modèle interne ────────────────────────────────────────────────────────

class _Role {
  static const _Role user = _Role._('user');
  static const _Role oria = _Role._('oria');
  final String name;
  const _Role._(this.name);
}

class _Message {
  final _Role role;
  final String text;
  final List<String> suggestions;
  final bool isError;
  _Message({
    required this.role,
    required this.text,
    this.suggestions = const [],
    this.isError = false,
  });
}

class _OriaAvatar extends StatelessWidget {
  const _OriaAvatar();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
    );
  }
}

class _AnimatedDots extends StatefulWidget {
  const _AnimatedDots();
  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = ((_ctrl.value - i * 0.2) % 1.0).clamp(0.0, 1.0);
            final phase = (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.textMedium.withOpacity(0.3 + 0.7 * phase),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

class _OriaLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.gradientStart, AppColors.gradientEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(
          Rect.fromCircle(center: Offset(cx, cy), radius: size.width));
    // Étoile 8 branches (spark)
    final path = Path();
    final r1 = size.width * 0.45;
    final r2 = size.width * 0.18;
    for (int i = 0; i < 8; i++) {
      final r = i.isEven ? r1 : r2;
      final a = (i / 8) * 2 * math.pi - math.pi / 2; // start en haut
      final x = cx + r * math.cos(a);
      final y = cy + r * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
