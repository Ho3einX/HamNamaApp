import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import 'session_controller.dart';

class BannedScreen extends ConsumerWidget {
  const BannedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final msg = s is Banned ? s.message : 'دسترسی شما محدود شده است.';
    return Scaffold(
      body: SafeArea(
        child: StateView(
          illustration: Illustrations.error,
          title: 'دسترسی مسدود است',
          message: '$msg\nاگر فکر می‌کنی اشتباهی رخ داده، با پشتیبانی تماس بگیر.',
          action: AppButton.outline(label: 'بررسی دوباره', expand: false, onPressed: () => ref.read(sessionProvider.notifier).retry()),
        ),
      ),
    );
  }
}
