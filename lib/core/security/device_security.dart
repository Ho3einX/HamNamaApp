import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Result of the native integrity checks (Kotlin `SecurityPlugin` / Swift `SecurityPlugin`).
///
/// These are *risk signals*, not proof: a determined attacker on a compromised device can hide them, and a few
/// legitimate devices trigger some of them. The app therefore never blocks on a single signal.
class DeviceRisk {
  const DeviceRisk({this.signals = const {}, this.signatureOk = true, this.checked = false});

  final Set<String> signals;
  final bool signatureOk;
  final bool checked;

  static const none = DeviceRisk();

  /// Weighted score: instrumentation and tampered signatures weigh most.
  int get score {
    var s = 0;
    for (final x in signals) {
      s += switch (x) {
        'frida' || 'hook_framework' || 'tampered_signature' => 5,
        'debugger' => 3,
        'root' || 'jailbreak' => 2,
        'emulator' || 'test_keys' || 'dangerous_props' => 1,
        _ => 1,
      };
    }
    if (!signatureOk) s += 5;
    return s;
  }

  /// Warn the user (e.g. rooted phone) but keep working.
  bool get isElevated => score >= 2;

  /// Several strong signals together: protected features (playback, payments) are disabled.
  bool get isCritical => score >= 7;

  factory DeviceRisk.fromMap(Map<Object?, Object?> m) => DeviceRisk(
    signals: ((m['signals'] as List?) ?? const []).map((e) => e.toString()).toSet(),
    signatureOk: m['signatureOk'] != false,
    checked: true,
  );
}

class DeviceSecurity {
  DeviceSecurity({MethodChannel? channel, EventChannel? captureEvents})
    : _ch = channel ?? const MethodChannel('ir.hampardeh/security'),
      _capture = captureEvents ?? const EventChannel('ir.hampardeh/capture');

  final MethodChannel _ch;
  final EventChannel _capture;

  Future<DeviceRisk> assess() async {
    if (kIsWeb) return DeviceRisk.none;
    try {
      final r = await _ch.invokeMapMethod<Object?, Object?>('assess').timeout(const Duration(seconds: 4));
      return r == null ? DeviceRisk.none : DeviceRisk.fromMap(r);
    } catch (_) {
      return DeviceRisk.none; // missing plugin (tests) or a check that failed: never crash or block on that
    }
  }

  /// Android: toggles FLAG_SECURE on the activity window (blocks screenshots, recordings and recents thumbnails).
  /// iOS has no equivalent API; capture is detected and the protected content is hidden instead.
  Future<void> setSecure(bool on) async {
    try {
      await _ch.invokeMethod<void>('setSecure', {'on': on});
    } catch (_) {}
  }

  /// iOS: emits true while the screen is recorded/mirrored. Android emits nothing (FLAG_SECURE handles it).
  Stream<bool> captureState() => _capture.receiveBroadcastStream().map((e) => e == true).handleError((_) {});

  Future<bool> isCaptured() async {
    try {
      return await _ch.invokeMethod<bool>('isCaptured') ?? false;
    } catch (_) {
      return false;
    }
  }
}
