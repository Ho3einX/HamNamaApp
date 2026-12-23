import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/presentation/session_controller.dart';
import 'providers.dart';

/// Reacts to foreground/background and connectivity changes:
/// * reconnects the realtime socket immediately when the app returns or the network comes back
/// * drains the offline request queue
class AppLifecycle with WidgetsBindingObserver {
  AppLifecycle(this._ref) {
    WidgetsBinding.instance.addObserver(this);
    _sub = _ref.read(connectivityProvider).onlineChanges.listen((online) {
      if (online) _resume();
    });
  }

  final Ref _ref;
  StreamSubscription<bool>? _sub;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _resume();
  }

  void _resume() {
    if (_ref.read(sessionProvider) is! SignedIn) return;
    _ref.read(socketClientProvider).kick();
    unawaited(_ref.read(offlineQueueProvider).drain());
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
  }
}

final appLifecycleProvider = Provider<AppLifecycle>((ref) {
  final l = AppLifecycle(ref);
  ref.onDispose(l.dispose);
  return l;
});
