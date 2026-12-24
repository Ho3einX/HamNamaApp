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
import '../../authentication/presentation/session_controller.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _first;
  late final TextEditingController _last;
  AvatarChoice? _avatar;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionProvider);
    final prof = s is SignedIn ? s.me.profile : null;
    _first = TextEditingController(text: prof?.firstName ?? '');
    _last = TextEditingController(text: prof?.lastName ?? '');
    final a = prof?.avatar;
    if (a != null && !a.custom) _avatar = AvatarChoice.preset(a.presetId);
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final me = await ref.read(authRepositoryProvider).completeProfile(
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        avatarPreset: _avatar?.presetId,
        avatarBase64: _avatar?.base64,
      );
      ref.invalidate(customAvatarProvider);
      ref.read(sessionProvider.notifier).signedIn(me);
      if (mounted) {
        showAppToast(context, 'پروفایل ذخیره شد.', success: true);
        Navigator.of(context).pop();
      }
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionProvider);
    final prof = s is SignedIn ? s.me.profile : null;
    return Scaffold(
      appBar: AppBar(title: const Text('ویرایش پروفایل')),
      floatingActionButton: NextFab(tooltip: 'ذخیره', icon: FLucideIcons.check, loading: _busy, onPressed: _save),
      body: Form(
        key: _form,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(Space.lg),
          children: [
            Center(
              child: _avatar?.bytes != null
                  ? CircleAvatar(radius: 48, backgroundImage: MemoryImage(_avatar!.bytes!))
                  : Hero(tag: 'me-avatar', child: UserAvatar(user: prof, size: 96, ring: true)),
            ),
            const SizedBox(height: Space.lg),
            TextFormField(
              controller: _first,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'نام', counterText: ''),
              validator: (v) => (v ?? '').trim().isEmpty ? 'نام را وارد کنید.' : null,
            ),
            const SizedBox(height: Space.sm),
            TextFormField(controller: _last, maxLength: 40, decoration: const InputDecoration(labelText: 'نام خانوادگی', counterText: '')),
            const SizedBox(height: Space.lg),
            AvatarPicker(value: _avatar, onChanged: (a) => setState(() => _avatar = a)),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}
