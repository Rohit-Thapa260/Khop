import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/links.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

class ThreadSummary {
  ThreadSummary(this.j);
  final Map<String, dynamic> j;
  String get healthPostId => j['healthPostId'] as String;
  String get parentUserId => j['parentUserId'] as String;
  String title(String lang) => lang == 'ne' && j['titleNe'] != null ? j['titleNe'] as String : j['title'] as String;
  String? get lastMessage => j['lastMessage'] as String?;
  DateTime? get lastAt => j['lastAt'] == null ? null : DateTime.parse(j['lastAt'] as String);
  int get unread => j['unread'] as int? ?? 0;
  List<String> get children => ((j['children'] as List?) ?? const []).cast<String>();
}

final threadsProvider = FutureProvider.autoDispose.family<List<ThreadSummary>, bool>((ref, staff) async {
  ref.watch(dataVersionProvider);
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>(staff ? '/hp/messages/threads' : '/messages/threads');
  return (r['items'] as List).map((e) => ThreadSummary(e as Map<String, dynamic>)).toList();
});

/// P14 (parent) / H16 (staff) · Messages inbox.
class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key, required this.staff});
  final bool staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(threadsProvider(staff));
    return KPage(
      gap: 12,
      onRefresh: () async => ref.invalidate(threadsProvider(staff)),
      header: KHeader(title: l.messages, subtitle: staff ? null : l.chatWithHealthPost),
      children: [
        ...async.when(
          loading: () => [const SkeletonList(count: 3, height: 72)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(threadsProvider(staff)))],
          data: (items) => items.isEmpty
              ? [
                  EmptyView(
                    icon: KIcons.message,
                    title: staff ? l.noConversations : l.noMessages,
                    message: staff ? null : l.noMessagesDesc,
                  ),
                ]
              : [
                  KCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, t) in items.indexed)
                          _ConversationRow(
                            title: t.title(context.lang),
                            preview: t.lastMessage ?? (t.children.isEmpty ? '' : t.children.join(', ')),
                            time: t.lastAt == null ? '' : f.time(t.lastAt!),
                            unread: t.unread,
                            last: i == items.length - 1,
                            onTap: () => context.push(staff ? '/hp/chat/${t.parentUserId}' : '/chat/${t.healthPostId}'),
                          ),
                      ],
                    ),
                  ),
                ],
        ),
        if (!staff) InfoBox(text: l.chatOnlyNote),
      ],
    );
  }
}

/// Figma "Conversation Row".
class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.title,
    required this.preview,
    required this.time,
    required this.unread,
    required this.onTap,
    this.last = false,
  });
  final String title;
  final String preview;
  final String time;
  final int unread;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: KColors.border)),
      ),
      child: Row(
        children: [
          Avatar(Avatar.initials(title), size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: KText.bodyMediumBold, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(preview, style: KText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(time, style: KText.captionSmall),
              const SizedBox(height: 6),
              if (unread > 0) CountBadge(context.fmt.n(unread)),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Thread {
  _Thread(this.j);
  final Map<String, dynamic> j;
  Map<String, dynamic> get post => j['healthPost'] as Map<String, dynamic>;
  Map<String, dynamic> get parent => j['parent'] as Map<String, dynamic>;
  List<Map<String, dynamic>> get items => (j['items'] as List).cast<Map<String, dynamic>>();
}

/// P15 (parent with a health post) / H17 (staff with a parent) · Chat.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, this.healthPostId, this.parentUserId, this.childId});
  final String? healthPostId; // parent side
  final String? parentUserId; // staff side
  final String? childId; // staff opening the chat from a child profile

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  String? _postId;
  String? _parentId;
  _Thread? _thread;
  Object? _error;
  bool _sending = false;
  Timer? _poll;

  bool get _isStaff => widget.healthPostId == null;

  @override
  void initState() {
    super.initState();
    _resolve();
    // Light polling while the chat is open (push also refreshes it when Firebase is configured).
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final s = ref.read(sessionProvider);
    final me = s is SessionLoggedIn ? s.me : null;
    try {
      if (!_isStaff) {
        _postId = widget.healthPostId;
        _parentId = me?.id;
      } else if (widget.childId != null) {
        final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/hp/children/${widget.childId}/chat');
        _postId = r['healthPostId'] as String;
        _parentId = r['parentUserId'] as String;
      } else {
        _postId = me?.activeMembership?.healthPost.id;
        _parentId = widget.parentUserId;
      }
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (_postId == null || _parentId == null) return;
    try {
      final r = await ref
          .read(apiProvider)
          .get<Map<String, dynamic>>('/messages', query: {'healthPostId': _postId, 'parentUserId': _parentId});
      if (!mounted) return;
      final before = _thread?.items.length ?? 0;
      setState(() {
        _thread = _Thread(r);
        _error = null;
      });
      if (_thread!.items.length != before) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
        });
      }
    } catch (e) {
      if (!silent && mounted) setState(() => _error = e);
    }
  }

  Future<void> _send([String? quick]) async {
    final body = (quick ?? _text.text).trim();
    if (body.isEmpty || _postId == null || _parentId == null) return;
    setState(() => _sending = true);
    try {
      await ref.read(apiProvider).post('/messages', {'healthPostId': _postId, 'parentUserId': _parentId, 'body': body});
      if (quick == null) _text.clear();
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = _thread;
    final title = t == null
        ? l.messages
        : _isStaff
        ? (t.parent['name'] as String? ?? t.parent['phone'] as String)
        : (context.lang == 'ne' && t.post['nameNe'] != null ? t.post['nameNe'] as String : t.post['name'] as String);
    final phone = t == null ? null : (_isStaff ? t.parent['phone'] : t.post['phone']) as String?;

    return Scaffold(
      backgroundColor: KColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: KColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  KIconButton(
                    icon: KIcons.chevronLeft,
                    size: 44,
                    semanticLabel: l.back,
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 8),
                  Avatar(Avatar.initials(title), size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title, style: KText.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (phone != null)
                    KIconButton(icon: KIcons.phone, size: 44, semanticLabel: l.call, onPressed: () => callPhone(phone)),
                ],
              ),
            ),
            const Divider(height: 1, color: KColors.border),
            Expanded(
              child: _error != null && t == null
                  ? ErrorView(error: _error!, onRetry: _resolve)
                  : t == null
                  ? const LoadingView()
                  : t.items.isEmpty
                  ? EmptyView(icon: KIcons.message, title: l.noMessages, message: l.chatOnlyNote)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: t.items.length,
                      itemBuilder: (_, i) {
                        final m = t.items[i];
                        final mine = m['mine'] as bool;
                        final at = DateTime.parse(m['createdAt'] as String).toLocal();
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                            decoration: BoxDecoration(
                              color: mine ? KColors.green700 : KColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: mine ? null : Border.all(color: KColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m['body'] as String,
                                  style: KText.bodySmall.copyWith(color: mine ? KColors.surface : KColors.ink),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  f.time(at),
                                  style: KText.captionSmall.copyWith(
                                    color: mine ? KColors.green100 : KColors.textSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (!_isStaff && t != null)
              Container(
                width: double.infinity,
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Wrap(
                    alignment: WrapAlignment.start,
                    spacing: 8,
                    children: [
                      for (final q in [l.quickWillBeThere, l.quickChangeTime, l.quickPleaseCall])
                        KChip(label: q, selected: false, onTap: () => _send(q)),
                    ],
                  ),
                ),
              ),
            Container(
              color: KColors.surface,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      style: KText.bodyMedium,
                      decoration: InputDecoration(
                        hintText: l.typeMessage,
                        fillColor: KColors.ground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: KColors.borderSoft),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: KColors.borderSoft),
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: l.send,
                    child: Material(
                      color: KColors.green700,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _sending ? null : () => _send(),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(child: KIcon(KIcons.send, size: 20, color: KColors.surface)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
