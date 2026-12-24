import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import 'subscription_providers.dart';

/// Manual bank transfer: the user pays the shown card, then submits the receipt details for admin approval.
class CardToCardScreen extends ConsumerStatefulWidget {
  const CardToCardScreen({super.key, required this.planId});
  final String planId;

  @override
  ConsumerState<CardToCardScreen> createState() => _CardToCardScreenState();
}

class _CardToCardScreenState extends ConsumerState<CardToCardScreen> {
  final _form = GlobalKey<FormState>();
  final _tracking = TextEditingController();
  final _last4 = TextEditingController();
  DateTime _paidAt = DateTime.now();
  Uint8List? _receipt;
  bool _busy = false;

  @override
  void dispose() {
    _tracking.dispose();
    _last4.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80, requestFullMetadata: false);
    if (f == null) return;
    final b = await f.readAsBytes();
    if (b.length > 3 * 1024 * 1024) {
      if (mounted) showAppToast(context, 'حجم تصویر رسید باید کمتر از ۳ مگابایت باشد.', error: true);
      return;
    }
    setState(() => _receipt = b);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(subscriptionsRepositoryProvider).submitCardToCard(
        planId: widget.planId,
        trackingCode: Fa.toAscii(_tracking.text.trim()),
        payerCardLast4: Fa.toAscii(_last4.text.trim()),
        paidAt: _paidAt,
        receiptBase64: _receipt == null ? null : base64Encode(_receipt!),
      );
      if (!mounted) return;
      showAppToast(context, 'رسید ثبت شد؛ پس از بررسی، اشتراک فعال می‌شود.', success: true);
      context.pushReplacement(Routes.payments);
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final methods = ref.watch(paymentMethodsProvider);
    final plan = ref.watch(plansProvider).value?.where((e) => e.id == widget.planId).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('کارت به کارت')),
      floatingActionButton: methods.value?.cardToCard == null ? null : NextFab(tooltip: 'ثبت رسید', icon: FLucideIcons.check, loading: _busy, onPressed: _submit),
      body: methods.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(paymentMethodsProvider)),
        data: (m) {
          final card = m.cardToCard;
          if (card == null) return const StateView(illustration: Illustrations.error, title: 'پرداخت کارت به کارت فعال نیست');
          return Form(
            key: _form,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(Space.md),
              children: [
                Container(
                  padding: const EdgeInsets.all(Space.lg),
                  decoration: BoxDecoration(gradient: p.brandGradient, borderRadius: const BorderRadius.all(Radius.circular(Radii.lg))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.cardBank ?? 'کارت مقصد', style: context.text.titleSmall?.copyWith(color: Colors.white70)),
                      const SizedBox(height: Space.sm),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                card.cardNumber.replaceAllMapped(RegExp(r'.{4}'), (x) => '${x.group(0)} ').trim(),
                                style: context.text.headlineSmall?.copyWith(color: Colors.white, letterSpacing: 1.5),
                              ),
                            ),
                            IconButton(
                              tooltip: 'کپی شماره کارت',
                              icon: const Icon(FLucideIcons.copy, color: Colors.white),
                              onPressed: () async {
                                await Clipboard.setData(ClipboardData(text: card.cardNumber));
                                if (context.mounted) showAppToast(context, 'شماره کارت کپی شد.');
                              },
                            ),
                          ],
                        ),
                      ),
                      if (card.cardHolder != null) Text('به نام ${card.cardHolder}', style: context.text.bodyMedium?.copyWith(color: Colors.white)),
                      if (plan != null) ...[
                        const SizedBox(height: Space.sm),
                        Text('مبلغ: ${Fa.money(plan.price)} · ${plan.name}', style: context.text.titleSmall?.copyWith(color: Colors.white)),
                      ],
                    ],
                  ),
                ),
                if (card.note != null) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Text(card.note!, style: context.text.bodySmall)),
                const SectionHeader(title: 'اطلاعات واریز', padding: EdgeInsets.only(top: Space.lg, bottom: Space.xs)),
                TextFormField(
                  controller: _tracking,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'کد پیگیری / شماره مرجع'),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹A-Za-z]')), LengthLimitingTextInputFormatter(40)],
                  validator: (v) => (v ?? '').trim().length < 4 ? 'کد پیگیری را کامل وارد کنید.' : null,
                ),
                const SizedBox(height: Space.sm),
                TextFormField(
                  controller: _last4,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '۴ رقم آخر کارت پرداخت‌کننده'),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')), LengthLimitingTextInputFormatter(4)],
                  validator: (v) => Fa.toAscii(v ?? '').length != 4 ? 'چهار رقم وارد کنید.' : null,
                ),
                const SizedBox(height: Space.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(FLucideIcons.calendarClock, color: p.link),
                  title: const Text('زمان واریز'),
                  subtitle: Text('${Fa.date(_paidAt)} · ${Fa.time(_paidAt)}'),
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: _paidAt, firstDate: DateTime.now().subtract(const Duration(days: 7)), lastDate: DateTime.now());
                    if (d == null || !context.mounted) return;
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_paidAt));
                    setState(() => _paidAt = DateTime(d.year, d.month, d.day, t?.hour ?? _paidAt.hour, t?.minute ?? _paidAt.minute));
                  },
                ),
                SurfaceCard(
                  onTap: _pickReceipt,
                  child: Row(
                    children: [
                      Icon(_receipt == null ? FLucideIcons.imagePlus : FLucideIcons.circleCheck, color: _receipt == null ? p.textSecondary : p.success),
                      const SizedBox(width: Space.sm),
                      Expanded(child: Text(_receipt == null ? 'تصویر رسید (اختیاری)' : 'تصویر رسید انتخاب شد', style: context.text.bodyMedium)),
                    ],
                  ),
                ),
                const SizedBox(height: 96),
              ],
            ),
          );
        },
      ),
    );
  }
}
