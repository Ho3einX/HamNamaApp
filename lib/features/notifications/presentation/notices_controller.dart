import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/providers.dart';
import '../../../core/storage/preferences.dart';
import '../domain/notice.dart';

/// Keeps the latest notices (newest first) and respects the user's notification preferences.
class NoticesController extends Notifier<List<Notice>> {
  @override
  List<Notice> build() => const [];

  void push(Notice n) {
    final prefs = ref.read(preferencesProvider);
    final roomOn = prefs.getBool(Preferences.notifyRoom) ?? true;
    if (!roomOn && n.kind != NoticeKind.kicked && n.kind != NoticeKind.roomEnded) return;
    state = [n, ...state].take(30).toList();
  }

  void clear() => state = const [];
}

final noticesProvider = NotifierProvider<NoticesController, List<Notice>>(NoticesController.new);
