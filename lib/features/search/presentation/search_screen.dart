import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/feedback.dart';
import '../../movies/domain/models.dart';
import '../../movies/presentation/widgets/movie_banner_card.dart';

/// Debounced search with cancellation of in-flight requests and infinite scrolling.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery});
  final String? initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _ctrl = TextEditingController(text: widget.initialQuery ?? '');
  final _scroll = ScrollController();
  Timer? _debounce;
  CancelToken? _cancel;
  final _items = <CatalogItem>[];
  String _query = '';
  int _page = 1;
  bool _hasMore = false;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) _search(_query, more: true);
    });
    if (_ctrl.text.isNotEmpty) _search(_ctrl.text);
  }

  @override
  void didUpdateWidget(covariant SearchScreen old) {
    super.didUpdateWidget(old);
    if (widget.initialQuery != null && widget.initialQuery != old.initialQuery) {
      _ctrl.text = widget.initialQuery!;
      _search(widget.initialQuery!);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cancel?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(v));
  }

  Future<void> _search(String raw, {bool more = false}) async {
    final q = raw.trim();
    if (more && (_loading || !_hasMore)) return;
    if (!more) {
      _cancel?.cancel();
      setState(() {
        _query = q;
        _items.clear();
        _page = 1;
        _hasMore = false;
        _error = null;
      });
      if (q.length < 2) return;
    }
    final token = _cancel = CancelToken();
    setState(() => _loading = true);
    try {
      final r = await ref.read(moviesRepositoryProvider).search(q, page: _page, cancel: token);
      if (token.isCancelled || q != _query) return;
      setState(() {
        final seen = _items.map((e) => e.id).toSet();
        _items.addAll(r.items.where((e) => seen.add(e.id)));
        _hasMore = r.hasMore && r.items.isNotEmpty;
        _page++;
      });
    } on AppFailure catch (f) {
      if (f.code != 'CANCELLED') setState(() => _error = f);
    } finally {
      if (mounted && identical(token, _cancel)) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.xs),
              child: TextField(
                controller: _ctrl,
                autofocus: widget.initialQuery == null,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: 'نام فیلم یا سریال',
                  prefixIcon: Icon(FLucideIcons.search, color: p.textMuted),
                  suffixIcon: _ctrl.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'پاک کردن',
                          icon: const Icon(FLucideIcons.x),
                          onPressed: () {
                            _ctrl.clear();
                            _search('');
                          },
                        ),
                ),
              ),
            ),
            Expanded(child: _results(context)),
          ],
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    if (_query.length < 2) {
      return const StateView(illustration: Illustrations.noResults, title: 'دنبال چه می‌گردی؟', message: 'حداقل دو حرف از نام فیلم یا سریال را بنویس.');
    }
    if (_items.isEmpty && _loading) return const LoadingView(label: 'در حال جستجو…');
    if (_items.isEmpty && _error != null) return ErrorView(error: _error!, onRetry: () => _search(_query));
    if (_items.isEmpty) return const StateView(illustration: Illustrations.noResults, title: 'نتیجه‌ای پیدا نشد', message: 'املای دیگری را امتحان کن.');
    return LayoutBuilder(
      builder: (context, c) => CustomScrollView(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(Space.md),
            sliver: SliverGrid.builder(
              gridDelegate: bannerGridDelegate(c.maxWidth),
              itemCount: _items.length,
              itemBuilder: (_, i) => MovieBannerCard(item: _items[i], heroScope: 'search', dense: true),
            ),
          ),
          if (_loading) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(Space.md), child: Center(child: BrandSpinner(size: 28)))),
        ],
      ),
    );
  }
}
