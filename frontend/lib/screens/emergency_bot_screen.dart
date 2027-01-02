import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/emergency_message_content.dart';
import 'services/ambulance_screen.dart';

typedef ChatSendFn =
    Future<ChatSendResult> Function(String message, {String? sessionId});
typedef ChatSessionsFetchFn = Future<List<ChatSessionSummary>> Function();
typedef ChatSessionDetailFetchFn =
    Future<ChatSessionDetail> Function(String sessionId);
typedef ChatSessionDeleteFn = Future<void> Function(String sessionId);
typedef ChatSessionsClearFn = Future<void> Function();

class EmergencyBotScreen extends StatefulWidget {
  const EmergencyBotScreen({
    super.key,
    this.sendChat,
    this.fetchSessions,
    this.fetchSessionDetail,
    this.deleteSession,
    this.clearAllSessions,
  });

  final ChatSendFn? sendChat;
  final ChatSessionsFetchFn? fetchSessions;
  final ChatSessionDetailFetchFn? fetchSessionDetail;
  final ChatSessionDeleteFn? deleteSession;
  final ChatSessionsClearFn? clearAllSessions;

  @override
  State<EmergencyBotScreen> createState() => _EmergencyBotScreenState();
}

class _EmergencyBotScreenState extends State<EmergencyBotScreen> {
  static const _greetingMessage = _ChatMessage(
    text:
        "Hi, I'm MEDI-TREE's emergency assistant. Describe what happened, and I'll guide you step by step.",
    isUser: false,
    isGreeting: true,
  );

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [_greetingMessage];
  String? _activeSessionId;
  int _chatEpoch = 0;
  bool _loading = false;

  static const List<String> _quickPrompts = [
    'Burn first aid',
    'Heavy bleeding',
    'Choking help',
    'Chest pain',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _startNewChat() {
    setState(() {
      _chatEpoch++;
      _activeSessionId = null;
      _loading = false;
      _controller.clear();
      _messages
        ..clear()
        ..add(_greetingMessage);
    });
  }

  void _applyLoadedSession(ChatSessionDetail detail) {
    setState(() {
      _chatEpoch++;
      _activeSessionId = detail.id;
      _loading = false;
      _controller.clear();
      _messages.clear();
      if (detail.messages.isEmpty) {
        _messages.add(_greetingMessage);
      } else {
        for (final msg in detail.messages) {
          _messages.add(
            _ChatMessage(
              text: msg.text,
              isUser: msg.isUser,
            ),
          );
        }
      }
    });
    _scrollToEnd();
  }

  Future<void> _openHistorySheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _ChatHistorySheet(
        activeSessionId: _activeSessionId,
        fetchSessions: widget.fetchSessions ?? ApiService.getChatSessions,
        fetchSessionDetail:
            widget.fetchSessionDetail ?? ApiService.getChatSession,
        deleteSession: widget.deleteSession ?? ApiService.deleteChatSession,
        clearAllSessions:
            widget.clearAllSessions ?? ApiService.clearAllChatSessions,
        onSessionLoaded: (detail) {
          Navigator.of(sheetContext).pop();
          if (!mounted) return;
          _applyLoadedSession(detail);
        },
        onActiveSessionDeleted: () {
          if (!mounted) return;
          _startNewChat();
        },
        onAllCleared: () {
          if (!mounted) return;
          _startNewChat();
        },
      ),
    );
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _loading) return;
    final epoch = _chatEpoch;
    final sessionId = _activeSessionId;
    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _loading = true;
      _controller.clear();
    });
    _scrollToEnd();
    try {
      final sendFn = widget.sendChat ?? ApiService.sendEmergencyChatSession;
      final result = await sendFn(text, sessionId: sessionId);
      if (!mounted || epoch != _chatEpoch) return;
      setState(() {
        if (result.sessionId != null && result.sessionId!.isNotEmpty) {
          _activeSessionId = result.sessionId;
        }
        _messages.add(_ChatMessage(text: result.reply, isUser: false));
      });
    } on ApiException catch (error) {
      if (!mounted || epoch != _chatEpoch) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted || epoch != _chatEpoch) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
        ),
      );
    } finally {
      if (mounted && epoch == _chatEpoch) {
        setState(() => _loading = false);
        _scrollToEnd();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildDisclaimer(),
            _buildQuickPrompts(),
            const SizedBox(height: 8),
            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFE2ECE8),
            ),
            Expanded(child: ClipRect(child: _buildMessages())),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
            tooltip: 'Back',
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: AppColors.danger,
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '24x7 Emergency Bot',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'First-aid guidance, anytime',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _startNewChat,
            icon: const Icon(
              Icons.add_comment_outlined,
              color: AppColors.ink,
              size: 21,
            ),
            tooltip: 'New Chat',
          ),
          IconButton(
            onPressed: _openHistorySheet,
            icon: const Icon(
              Icons.history_rounded,
              color: AppColors.ink,
              size: 22,
            ),
            tooltip: 'Chat History',
          ),
        ],
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'First-aid guidance only. For life-threatening emergencies, call 108/112 immediately.',
              style: TextStyle(
                color: Color(0xFFB91C1C),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPrompts() {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _quickPrompts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final prompt = _quickPrompts[index];
          return ActionChip(
            label: Text(prompt),
            onPressed: _loading ? null : () => _send(prompt),
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.border),
            labelStyle: const TextStyle(
              color: AppColors.ink,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessages() {
    final itemCount = _messages.length + (_loading ? 1 : 0);
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index >= _messages.length) {
          return const _TypingBubble();
        }
        final message = _messages[index];
        return _MessageBubble(message: message);
      },
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: !_loading,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: _send,
                decoration: InputDecoration(
                  hintText: 'Describe the emergency...',
                  filled: true,
                  fillColor: AppColors.aquaMist,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.royal),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              height: 48,
              child: FilledButton(
                onPressed: _loading ? null : () => _send(_controller.text),
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: AppColors.royal,
                  disabledBackgroundColor: AppColors.royal.withValues(
                    alpha: 0.4,
                  ),
                  shape: const CircleBorder(),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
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

class _ChatHistorySheet extends StatefulWidget {
  const _ChatHistorySheet({
    required this.activeSessionId,
    required this.fetchSessions,
    required this.fetchSessionDetail,
    required this.deleteSession,
    required this.clearAllSessions,
    required this.onSessionLoaded,
    required this.onActiveSessionDeleted,
    required this.onAllCleared,
  });

  final String? activeSessionId;
  final ChatSessionsFetchFn fetchSessions;
  final ChatSessionDetailFetchFn fetchSessionDetail;
  final ChatSessionDeleteFn deleteSession;
  final ChatSessionsClearFn clearAllSessions;
  final ValueChanged<ChatSessionDetail> onSessionLoaded;
  final VoidCallback onActiveSessionDeleted;
  final VoidCallback onAllCleared;

  @override
  State<_ChatHistorySheet> createState() => _ChatHistorySheetState();
}

class _ChatHistorySheetState extends State<_ChatHistorySheet> {
  List<ChatSessionSummary> _sessions = const [];
  bool _loading = true;
  bool _clearing = false;
  String? _openingSessionId;
  String? _deletingSessionId;
  String? _error;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loading = true;
      _error = null;
      _actionError = null;
    });
    try {
      final list = await widget.fetchSessions();
      if (!mounted) return;
      setState(() => _sessions = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load chat history. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSession(ChatSessionSummary session) async {
    if (_openingSessionId != null || _clearing) return;
    setState(() {
      _openingSessionId = session.id;
      _actionError = null;
    });
    try {
      final detail = await widget.fetchSessionDetail(session.id);
      if (!mounted) return;
      widget.onSessionLoaded(detail);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _actionError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _actionError = 'Could not open this conversation. Try again.',
      );
    } finally {
      if (mounted) setState(() => _openingSessionId = null);
    }
  }

  Future<void> _deleteSession(ChatSessionSummary session) async {
    if (_deletingSessionId != null || _clearing) return;
    setState(() {
      _deletingSessionId = session.id;
      _actionError = null;
    });
    try {
      await widget.deleteSession(session.id);
      if (!mounted) return;
      setState(() {
        _sessions = _sessions.where((s) => s.id != session.id).toList();
      });
      if (session.id == widget.activeSessionId) {
        widget.onActiveSessionDeleted();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _actionError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _actionError = 'Could not delete conversation.');
    } finally {
      if (mounted) setState(() => _deletingSessionId = null);
    }
  }

  Future<void> _confirmClearAll() async {
    if (_sessions.isEmpty || _clearing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all conversations?'),
        content: const Text(
          'This will permanently delete your saved emergency chat history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _clearing = true;
      _actionError = null;
    });
    try {
      await widget.clearAllSessions();
      if (!mounted) return;
      setState(() => _sessions = const []);
      widget.onAllCleared();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _actionError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _actionError = 'Could not clear chat history.');
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  String _formatTimestamp(DateTime? raw) {
    if (raw == null) return '';
    final dt = raw.toLocal();
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60 && !diff.isNegative) return 'Just now';
    if (diff.inMinutes < 60 && !diff.isNegative) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24 && !diff.isNegative) return '${diff.inHours}h ago';
    if (diff.inDays < 7 && !diff.isNegative) return '${diff.inDays}d ago';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[dt.month - 1];
    if (dt.year == now.year) return '${dt.day} $month';
    return '${dt.day} $month ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD5E2DD),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  color: AppColors.deepTeal,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Chat History',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: (_loading || _clearing || _sessions.isEmpty)
                      ? null
                      : _confirmClearAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: _clearing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Clear all',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _botBubbleBorder),
          if (_actionError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                _actionError!,
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Flexible(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.deepTeal,
                      ),
                    ),
                  )
                : _error != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 36,
                      horizontal: 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: AppColors.muted,
                          size: 36,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _loadSessions,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.deepTeal,
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _sessions.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          color: AppColors.subtle,
                          size: 40,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No past conversations yet',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    itemCount: _sessions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final session = _sessions[index];
                      final isActive = session.id == widget.activeSessionId;
                      final isOpening = _openingSessionId == session.id;
                      final isDeleting = _deletingSessionId == session.id;
                      final timeLabel = _formatTimestamp(session.updatedAt);
                      final preview = session.lastMessage;
                      return Material(
                        color: isActive
                            ? AppColors.deepTeal.withValues(alpha: 0.08)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _openSession(session),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isActive
                                    ? AppColors.deepTeal
                                    : _botBubbleBorder,
                                width: isActive ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        session.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          if (preview.isNotEmpty)
                                            Expanded(
                                              child: Text(
                                                preview,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AppColors.muted,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          if (preview.isNotEmpty &&
                                              timeLabel.isNotEmpty)
                                            const Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 5,
                                              ),
                                              child: Text(
                                                '•',
                                                style: TextStyle(
                                                  color: AppColors.subtle,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          if (timeLabel.isNotEmpty)
                                            Text(
                                              timeLabel,
                                              style: const TextStyle(
                                                color: AppColors.subtle,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (isOpening || isDeleting)
                                  const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.deepTeal,
                                      ),
                                    ),
                                  )
                                else
                                  IconButton(
                                    onPressed: () => _deleteSession(session),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.muted,
                                      size: 20,
                                    ),
                                    tooltip: 'Delete conversation',
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.isGreeting = false,
  });

  final String text;
  final bool isUser;
  final bool isGreeting;
}

const Color _botBubbleBorder = Color(0xFFE2ECE8);
const Color _botAvatarBg = Color(0xFFE1F6EF);
const Color _botAvatarBorder = Color(0xFFC1E8DC);

class _BotAvatar extends StatelessWidget {
  const _BotAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: _botAvatarBg,
        shape: BoxShape.circle,
        border: Border.all(color: _botAvatarBorder),
      ),
      child: const Icon(
        Icons.health_and_safety_rounded,
        color: AppColors.deepTeal,
        size: 16,
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (message.isUser) {
      final maxUserWidth = (screenWidth * 0.80).clamp(160.0, screenWidth - 48);
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxUserWidth),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.deepTeal, AppColors.deepEmerald],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(4),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.deepTeal.withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            message.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    final showActionStrip = hasEmergencyActionTrigger(
      message.text,
      isGreeting: message.isGreeting,
    );
    // Reserve room for ListView horizontal padding (32) + avatar (30) + gap (8).
    final availableForBubble = math.max(160.0, screenWidth - 70);
    final maxBotWidth = math.min(screenWidth * 0.85, availableForBubble);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: _BotAvatar(),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 4),
                  child: Text(
                    'MediTree AI',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                Container(
                  constraints: BoxConstraints(maxWidth: maxBotWidth),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                    border: Border.all(color: _botBubbleBorder),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmergencyMessageContent(
                        text: message.text,
                        isGreeting: message.isGreeting,
                      ),
                      if (showActionStrip) ...[
                        const SizedBox(height: 10),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: _botBubbleBorder,
                        ),
                        const SizedBox(height: 9),
                        const _EmergencyActionStrip(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyActionStrip extends StatelessWidget {
  const _EmergencyActionStrip();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Material(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.of(context).push(premiumRoute(const AmbulanceScreen()));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.emergency_rounded,
                    size: 15,
                    color: Color(0xFFB91C1C),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Book Ambulance',
                    style: TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Color(0xFFB91C1C),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: _BotAvatar(),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 2, bottom: 4),
                child: Text(
                  'MediTree AI',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                  border: Border.all(color: _botBubbleBorder),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (index) {
                            final phase =
                                ((_controller.value - (index * 0.18)) % 1.0 +
                                    1.0) %
                                1.0;
                            final wave = disableAnimations
                                ? 0.5
                                : math.max(
                                    0.0,
                                    math.sin(phase * math.pi * 2),
                                  );
                            return Container(
                              width: 6,
                              height: 6,
                              margin: EdgeInsets.only(
                                right: index < 2 ? 4 : 0,
                                top: disableAnimations ? 0 : (1 - wave) * 3,
                                bottom: disableAnimations ? 0 : wave * 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.deepTeal.withValues(
                                  alpha: 0.35 + (wave * 0.65),
                                ),
                                shape: BoxShape.circle,
                              ),
                            );
                          }),
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'MediTree AI is typing...',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
