import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../shared/widgets/avatar_picker.dart';
import '../domain/user.dart';
import 'session_controller.dart';

class ProfileCompletionScreen extends ConsumerStatefulWidget {
  const ProfileCompletionScreen({super.key});

  @override
  ConsumerState<ProfileCompletionScreen> createState() => _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends ConsumerState<ProfileCompletionScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  AvatarChoice? _avatar = const AvatarChoice.preset('preset-01');
  bool _busy = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final me = await ref.read(authRepositoryProvider).completeProfile(
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        avatarPreset: _avatar?.presetId,
        avatarBase64: _avatar?.base64,
      );
      ref.read(sessionProvider.notifier).signedIn(me);
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validateName(String? v, {bool required = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? 'نام را وارد کنید.' : null;
    if (t.length > 40) return 'حداکثر ۴۰ کاراکتر.';
    if (RegExp(r'[<>{}\\]').hasMatch(t)) return 'نویسه‌های غیرمجاز.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final preview = PublicUser(
      id: 'preview',
      firstName: _first.text.isEmpty ? 'نام شما' : _first.text,
      lastName: _last.text,
      avatar: _avatar?.presetId != null ? AvatarRef.preset(_avatar!.presetId) : null,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('تکمیل پروفایل'),
        actions: [AppButton.ghost(label: 'خروج', onPressed: () => ref.read(sessionProvider.notifier).logout())],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(Space.lg),
            children: [
              Center(
                child: Column(
                  children: [
                    _avatar?.bytes != null
                        ? Container(
                            width: 96,
                            height: 96,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(shape: BoxShape.circle, color: p.primary.withValues(alpha: p.isDark ? .35 : .22)),
                            child: ClipOval(child: Image.memory(_avatar!.bytes!, fit: BoxFit.cover)),
                          )
                        : UserAvatar(user: preview, size: 96, ring: true),
                    const SizedBox(height: Space.sm),
                    Text(preview.displayName, style: context.text.titleLarge),
                  ],
                ),
              ),
              const SizedBox(height: Space.xl),
              TextFormField(
                controller: _first,
                textInputAction: TextInputAction.next,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'نام', prefixIcon: Icon(FLucideIcons.user), counterText: ''),
                validator: _validateName,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: Space.sm),
              TextFormField(
                controller: _last,
                textInputAction: TextInputAction.done,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'نام خانوادگی (اختیاری)', counterText: ''),
                validator: (v) => _validateName(v, required: false),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: Space.lg),
              Text('انتخاب آواتار', style: context.text.titleMedium),
              const SizedBox(height: Space.sm),
              AvatarPicker(value: _avatar, onChanged: (a) => setState(() => _avatar = a)),
              const SizedBox(height: Space.xs),
              Text('تصویر شخصی رمزنگاری‌شده روی سرور نگهداری می‌شود.', style: context.text.bodySmall),
              const SizedBox(height: Space.xl),
              AppButton(label: 'ورود به هم‌نما', loading: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
