import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import 'auth_layout.dart';
import 'session_controller.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone});
  final String phone;

  static const length = 5;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> with SingleTickerProviderStateMixin {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Timer? _timer;
  int _cooldown = 60;
  int? _resendsLeft;
  bool _busy = false;
  bool _resending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startCooldown(60);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown = (_cooldown - 1).clamp(0, 999));
      if (_cooldown == 0) t.cancel();
    });
  }

  Future<void> _verify() async {
    final code = Fa.toAscii(_ctrl.text);
    if (code.length != OtpScreen.length || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref.read(authRepositoryProvider).verifyOtp(widget.phone, code);
      TextInput.finishAutofillContext();
      ref.read(sessionProvider.notifier).signedIn(r.user);
    } on AppFailure catch (f) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
      _ctrl.clear();
      setState(() => _error = f.message);
      _focus.requestFocus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      final r = await ref.read(authRepositoryProvider).resendOtp(widget.phone);
      _resendsLeft = r.resendsLeft;
      _startCooldown(r.resendIn);
      if (mounted) showAppToast(context, 'کد جدید ارسال شد.', success: true);
    } on AppFailure catch (f) {
      if (f.retryAfter != null) _startCooldown(f.retryAfter!.inSeconds);
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final canResend = _cooldown == 0 && !_resending && (_resendsLeft == null || _resendsLeft! > 0);
    return AuthLayout(
      title: 'کد تأیید',
      subtitle: 'کد ${Fa.digits(OtpScreen.length)} رقمی ارسال‌شده به ${Fa.digits(widget.phone)} را وارد کن.',
      action: AppButton(label: 'تأیید و ورود', loading: _busy, onPressed: _ctrl.text.length == OtpScreen.length ? _verify : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final t = _shake.value;
              final dx = t == 0 ? 0.0 : 10 * (1 - t) * (((t * 8).floor().isEven) ? 1 : -1);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: _OtpBoxes(controller: _ctrl, focus: _focus, error: _error != null, onChanged: (_) {
              setState(() {});
              if (_ctrl.text.length == OtpScreen.length) _verify();
            }),
          ),
          AnimatedSwitcher(
            duration: Motion.fast,
            child: _error == null
                ? const SizedBox(height: Space.md)
                : Padding(
                    key: ValueKey(_error),
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(_error!, style: context.text.bodyMedium?.copyWith(color: p.danger), textAlign: TextAlign.center),
                  ),
          ),
          const SizedBox(height: Space.md),
          Center(
            child: canResend
                ? AppButton.ghost(label: 'ارسال دوباره کد', icon: FLucideIcons.rotateCw, loading: _resending, onPressed: _resend)
                : Semantics(
                    liveRegion: true,
                    child: Text(
                      _cooldown > 0
                          ? 'ارسال دوباره تا ${Fa.duration(Duration(seconds: _cooldown))}'
                          : 'سقف ارسال دوباره برای این شبکه پر شده است.',
                      style: context.text.bodyMedium,
                    ),
                  ),
          ),
          if (_resendsLeft != null && _resendsLeft! > 0)
            Center(child: Text('${Fa.digits(_resendsLeft)} بار دیگر می‌توانی کد بگیری.', style: context.text.bodySmall)),
        ],
      ),
    );
  }
}

/// One hidden text field drives the visual boxes: SMS autofill and paste work naturally.
class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({required this.controller, required this.focus, required this.error, required this.onChanged});
  final TextEditingController controller;
  final FocusNode focus;
  final bool error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              focusNode: focus,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')), LengthLimitingTextInputFormatter(OtpScreen.length)],
              onChanged: onChanged,
              showCursor: false,
              enableInteractiveSelection: false,
            ),
          ),
          GestureDetector(
            onTap: focus.requestFocus,
            child: Semantics(
              label: 'کد تأیید',
              value: controller.text,
              // No LayoutBuilder here: the auth layout measures intrinsic height, which LayoutBuilder can't provide.
              child: Builder(
                builder: (context) {
                  final c = BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - Space.lg * 2);
                  final box = ((c.maxWidth - Space.xs * (OtpScreen.length - 1)) / OtpScreen.length).clamp(40.0, 60.0);
                  return ListenableBuilder(
                    listenable: Listenable.merge([controller, focus]),
                    builder: (context, _) {
                      final t = controller.text;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < OtpScreen.length; i++) ...[
                            if (i > 0) const SizedBox(width: Space.xs),
                            AnimatedContainer(
                              duration: Motion.fast,
                              width: box,
                              height: box * 1.15,
                              alignment: Alignment.center,
                              // state is shown by fill tone only (no outlines)
                              decoration: BoxDecoration(
                                color: error
                                    ? p.danger.withValues(alpha: p.isDark ? .18 : .10)
                                    : (focus.hasFocus && i == t.length ? p.surfaceHighest : (i < t.length ? p.primary.withValues(alpha: p.isDark ? .20 : .12) : p.surfaceHigh)),
                                borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
                              ),
                              child: Text(i < t.length ? Fa.digits(t[i]) : '', style: context.text.headlineMedium),
                            ),
                          ],
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
