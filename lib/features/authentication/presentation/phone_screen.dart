import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import 'auth_layout.dart';
import 'session_controller.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = Fa.normalizePhone(_ctrl.text);
    if (phone == null) {
      setState(() => _error = 'شماره موبایل را به‌شکل ۰۹۱۲۳۴۵۶۷۸۹ وارد کنید.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendOtp(phone);
      if (mounted) context.push(Routes.otp, extra: phone);
    } on AppFailure catch (f) {
      // a cooldown means a code was already sent recently: continue to the code screen
      if (f.code == 'OTP_COOLDOWN' && mounted) {
        context.push(Routes.otp, extra: phone);
      } else {
        setState(() => _error = f.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reason = switch (ref.watch(sessionProvider)) {
      SignedOut(:final reason) => reason,
      _ => null,
    };
    return AuthLayout(
      leading: const SizedBox.shrink(),
      title: 'ورود به هم‌نما',
      subtitle: 'شماره موبایلت را وارد کن تا کد تأیید برایت پیامک شود.',
      action: NextFab(tooltip: 'دریافت کد', loading: _busy, onPressed: _submit),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (reason != null) ...[
            Container(
              padding: const EdgeInsets.all(Space.sm),
              decoration: BoxDecoration(color: p.warning.withValues(alpha: .12), borderRadius: Radii.card),
              child: Text(reason, style: context.text.bodyMedium?.copyWith(color: p.warning)),
            ),
            const SizedBox(height: Space.md),
          ],
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹+ ]')), LengthLimitingTextInputFormatter(16)],
              textAlign: TextAlign.center,
              style: context.text.titleLarge?.copyWith(letterSpacing: 2),
              decoration: InputDecoration(
                hintText: '09123456789',
                prefixIcon: const Icon(FLucideIcons.smartphone),
                suffixIcon: const SizedBox(width: 48),
                errorText: _error,
                errorMaxLines: 3,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ),
          const SizedBox(height: Space.md),
          Text('با ورود، قوانین و حریم خصوصی هم‌نما را می‌پذیری.', style: context.text.bodySmall?.copyWith(color: p.textMuted), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
