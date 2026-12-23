import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Coarse online/offline signal. "Online" only means a network interface is up; real reachability is learned from
/// request results, so the UI never claims the backend is reachable based on this alone.
class ConnectivityService {
  ConnectivityService([Connectivity? c]) : _c = c ?? Connectivity();
  final Connectivity _c;

  Stream<bool> get onlineChanges => _c.onConnectivityChanged.map(_isOnline).distinct();

  Future<bool> isOnline() async {
    try {
      return _isOnline(await _c.checkConnectivity());
    } catch (_) {
      return true;
    }
  }

  static bool _isOnline(List<ConnectivityResult> r) => r.any((e) => e != ConnectivityResult.none);
}
