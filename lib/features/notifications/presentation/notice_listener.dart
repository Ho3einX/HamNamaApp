import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/feedback.dart';
import '../domain/notice.dart';
import 'notices_controller.dart';

/// Shows realtime notices (join requests, approvals, room ending…) as in-app toasts, wherever the user is.
class NoticeListener extends ConsumerWidget {
  const NoticeListener({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<List<Notice>>(noticesProvider, (prev, next) {
      if (next.isEmpty || (prev != null && prev.isNotEmpty && identical(prev.first, next.first))) return;
      final n = next.first;
      showAppToast(context, n.message, error: n.kind == NoticeKind.kicked || n.kind == NoticeKind.joinRejected, success: n.kind == NoticeKind.joinAccepted);
    });
    return child;
  }
}
