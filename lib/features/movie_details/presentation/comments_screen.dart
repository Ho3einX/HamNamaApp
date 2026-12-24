import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../movies/domain/models.dart';

class CommentsScreen extends ConsumerStatefulWidget {
  const CommentsScreen({super.key, required this.movieId});
  final String movieId;

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _items = <MovieComment>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  bool _sending = false;
  Object? _error;
  MovieComment? _replyTo;

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) _load();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading || (!_hasMore && !reset)) return;
    setState(() {
      _loading = true;
      if (reset) {
        _page = 1;
        _hasMore = true;
      }
    });
    try {
      final r = await ref.read(moviesRepositoryProvider).comments(widget.movieId, page: _page);
      setState(() {
        if (reset) _items.clear();
        _items.addAll(r.items);
        _hasMore = r.hasMore;
        _page++;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final t = _input.text.trim();
    if (t.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final c = await ref.read(moviesRepositoryProvider).addComment(widget.movieId, t, parentId: _replyTo?.id);
      final me = ref.read(sessionProvider);
      final name = me is SignedIn ? me.me.profile?.displayName : null;
      setState(() {
        _items.insert(0, MovieComment(id: c.id, body: c.body, parentId: c.parentId, createdAt: c.createdAt, authorId: me is SignedIn ? me.me.id : null, authorName: name));
        _input.clear();
        _replyTo = null;
      });
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(MovieComment c) async {
    if (!await confirm(context, title: 'حذف نظر', message: 'این نظر حذف شود؟', destructive: true, confirmLabel: 'حذف')) return;
    try {
      await ref.read(moviesRepositoryProvider).deleteComment(c.id);
      setState(() => _items.removeWhere((e) => e.id == c.id));
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final myId = ref.watch(currentUserIdProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('نظرات')),
      body: Column(
        children: [
          Expanded(
            child: _items.isEmpty && _loading
                ? const LoadingView()
                : _items.isEmpty && _error != null
                ? ErrorView(error: _error!, onRetry: () => _load(reset: true))
                : _items.isEmpty
                ? const StateView(illustration: Illustrations.chat, title: 'هنوز نظری ثبت نشده', message: 'اولین نفری باش که نظر می‌دهد.')
                : RefreshIndicator(
                    onRefresh: () => _load(reset: true),
                    child: ListView.separated(
                      controller: _scroll,
                      padding: const EdgeInsets.all(Space.md),
                      itemCount: _items.length + (_hasMore ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: Space.xs),
                      itemBuilder: (_, i) {
                        if (i >= _items.length) return const Padding(padding: EdgeInsets.all(Space.md), child: Center(child: BrandSpinner(size: 24)));
                        final c = _items[i];
                        return SurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(c.authorName ?? 'کاربر', style: context.text.titleSmall)),
                                  Text(Fa.relative(c.createdAt), style: context.text.labelSmall),
                                ],
                              ),
                              if (c.parentId != null) Text('در پاسخ به یک نظر', style: context.text.labelSmall?.copyWith(color: p.gold)),
                              const SizedBox(height: Space.xxs),
                              Text(c.body, style: context.text.bodyLarge),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(onPressed: () => setState(() => _replyTo = c), child: const Text('پاسخ')),
                                  if (c.authorId != null && c.authorId == myId) TextButton(onPressed: () => _delete(c), child: Text('حذف', style: TextStyle(color: p.danger))),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Material(
            color: p.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(Space.sm),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_replyTo != null)
                      Row(
                        children: [
                          Icon(FLucideIcons.reply, size: 14, color: p.primary),
                          const SizedBox(width: 4),
                          Expanded(child: Text('پاسخ به ${_replyTo!.authorName ?? 'کاربر'}', style: context.text.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          IconButton(tooltip: 'لغو پاسخ', onPressed: () => setState(() => _replyTo = null), icon: const Icon(FLucideIcons.x, size: 16)),
                        ],
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            decoration: const InputDecoration(hintText: 'نظرت را بنویس…', counterText: ''),
                          ),
                        ),
                        const SizedBox(width: Space.xs),
                        IconButton.filled(
                          tooltip: 'ارسال',
                          onPressed: _sending ? null : _send,
                          icon: _sending ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(FLucideIcons.sendHorizontal),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
