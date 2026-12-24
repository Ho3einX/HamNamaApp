import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/media_image.dart';
import '../../../core/widgets/surfaces.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../movie_details/presentation/widgets/variant_list.dart';
import '../../movies/domain/models.dart';
import '../../movies/presentation/providers.dart';
import '../../rooms/presentation/room_controller.dart';
import '../../subscriptions/presentation/subscription_providers.dart';

/// Three steps on one page: name → title/episode/quality → review & create. Rooms are always private.
class CreateRoomScreen extends ConsumerStatefulWidget {
  const CreateRoomScreen({super.key, this.movieId, this.mediaId});
  final String? movieId;
  final String? mediaId;

  @override
  ConsumerState<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends ConsumerState<CreateRoomScreen> {
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  String? _mediaId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _mediaId = widget.mediaId;
    final s = ref.read(sessionProvider);
    final first = s is SignedIn ? s.me.profile?.firstName : null;
    _name.text = first == null ? 'اتاق تماشای من' : 'اتاق $first';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create(MovieDetails d) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(roomControllerProvider.notifier).create(name: _name.text.trim(), movieId: d.id, mediaId: _mediaId);
      ref.invalidate(mySubscriptionProvider);
      if (mounted) context.pushReplacement(Routes.room);
    } on AppFailure catch (f) {
      if (!mounted) return;
      if (f.isFeatureLocked) {
        final go = await confirm(context, title: 'سهمیه تمام شده', message: '${f.message}\nبا اشتراک ویژه محدودیتی نداری.', confirmLabel: 'مشاهده اشتراک‌ها');
        if (go && mounted) context.push(Routes.plans);
      } else {
        showFailure(context, f);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final id = widget.movieId;
    if (id == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('ساخت اتاق')),
        body: StateView(
          illustration: Illustrations.createRoom,
          title: 'اول یک فیلم انتخاب کن',
          action: AppButton(label: 'رفتن به خانه', expand: false, onPressed: () => context.go(Routes.home)),
        ),
      );
    }
    final details = ref.watch(movieDetailsProvider(id));
    final sub = ref.watch(mySubscriptionProvider).value;
    final ready = details.value;
    return Scaffold(
      appBar: AppBar(title: const Text('ساخت اتاق')),
      floatingActionButton: ready == null ? null : NextFab(tooltip: 'ساخت اتاق', icon: FLucideIcons.check, loading: _busy, onPressed: () => _create(ready)),
      body: details.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(movieDetailsProvider(id))),
        data: (d) => Form(
          key: _form,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(Space.md),
            children: [
              SurfaceCard(
                child: Row(
                  children: [
                    SizedBox(width: 64, child: MediaImage(url: d.poster, aspectRatio: 2 / 3)),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.title, style: context.text.titleMedium),
                          if (_mediaId != null) Text(d.labelFor(_mediaId!), style: context.text.bodySmall?.copyWith(color: p.link)),
                          if (_mediaId == null) Text('نسخه را پایین‌تر انتخاب کن (یا بعداً در اتاق).', style: context.text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SectionHeader(title: 'نام اتاق', padding: EdgeInsets.only(top: Space.lg, bottom: Space.xs)),
              TextFormField(
                controller: _name,
                maxLength: 60,
                decoration: const InputDecoration(prefixIcon: Icon(FLucideIcons.pencil), counterText: ''),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'نام اتاق را بنویس.';
                  if (RegExp(r'[<>{}\\]').hasMatch(t)) return 'نویسه‌های غیرمجاز.';
                  return null;
                },
              ),
              const SizedBox(height: Space.sm),
              Container(
                padding: const EdgeInsets.all(Space.sm),
                decoration: BoxDecoration(color: p.surfaceHigh, borderRadius: Radii.card),
                child: Row(
                  children: [
                    Icon(FLucideIcons.lock, color: p.link, size: 18),
                    const SizedBox(width: Space.xs),
                    Expanded(child: Text('اتاق خصوصی است: فقط با لینک دعوت و تأیید تو می‌شود وارد شد (حداکثر ۱۰ نفر).', style: context.text.bodySmall)),
                  ],
                ),
              ),
              SectionHeader(title: d.isSeries ? 'قسمت و کیفیت' : 'نسخه و کیفیت', padding: const EdgeInsets.only(top: Space.lg, bottom: Space.xs)),
              VariantList(details: d, selectedMediaId: _mediaId, onSelect: (v) => setState(() => _mediaId = v.mediaId)),
              if (sub != null && sub.roomsPerWeek != null)
                Padding(
                  padding: const EdgeInsets.only(top: Space.md),
                  child: Text('سهمیهٔ این هفته: ${Fa.digits(sub.roomsThisWeek)} از ${Fa.digits(sub.roomsPerWeek)} اتاق', style: context.text.bodySmall),
                ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 96),
            ],
          ),
        ),
      ),
    );
  }
}
