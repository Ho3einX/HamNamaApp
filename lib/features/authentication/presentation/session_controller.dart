import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../domain/user.dart';

sealed class SessionState {
  const SessionState();
}

class SessionLoading extends SessionState {
  const SessionLoading();
}

class SignedOut extends SessionState {
  const SignedOut({this.reason});
  final String? reason;
}

class NeedsProfile extends SessionState {
  const NeedsProfile(this.me);
  final Me me;
}

class SignedIn extends SessionState {
  const SignedIn(this.me, {this.offline = false});
  final Me me;
  final bool offline;
}

class Banned extends SessionState {
  const Banned(this.message);
  final String message;
}

/// App-wide authentication state. Restores the session at start-up, reacts to expiry/revocation from any request.
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    final api = ref.watch(apiClientProvider);
    api.onSessionExpired = (f) => unawaited(_expired(f));
    unawaited(_restore());
    return const SessionLoading();
  }

  Future<void> _restore() async {
    final repo = ref.read(authRepositoryProvider);
    if (!await repo.hasSession()) {
      state = const SignedOut();
      return;
    }
    try {
      final me = await repo.me();
      _apply(me);
    } on AppFailure catch (f) {
      if (f.isNetwork) {
        final cached = await ref.read(encryptedCacheProvider).get<Map<String, dynamic>>('me');
        state = cached != null ? SignedIn(Me.fromJson(cached), offline: true) : const SignedOut();
        return;
      }
      if (f.isBanned) {
        state = Banned(f.message);
        return;
      }
      await repo.clearLocal();
      state = const SignedOut();
    }
  }

  Future<void> retry() => _restore();

  void _apply(Me me) {
    unawaited(
      ref.read(encryptedCacheProvider).put('me', {
        'id': me.id,
        'phone': me.phone,
        'role': me.role,
        'profileDone': me.profileDone,
        'profile': me.profile == null
            ? null
            : {
                'id': me.profile!.id,
                'firstName': me.profile!.firstName,
                'lastName': me.profile!.lastName,
                'avatar': me.profile!.avatar == null
                    ? null
                    : me.profile!.avatar!.custom
                    ? {'type': 'custom', 'version': me.profile!.avatar!.version}
                    : {'type': 'preset', 'id': me.profile!.avatar!.presetId},
              },
      }, ttl: const Duration(days: 30)),
    );
    state = me.profileDone ? SignedIn(me) : NeedsProfile(me);
  }

  /// Called after a successful OTP verification or profile update.
  void signedIn(Me me) => _apply(me);

  Future<void> refreshMe() async {
    try {
      _apply(await ref.read(authRepositoryProvider).me());
    } catch (_) {}
  }

  Future<void> logout() async {
    await ref.read(socketClientProvider).disconnect();
    await ref.read(offlineQueueProvider).clear();
    ref.read(mediaRepositoryProvider).clear();
    await ref.read(authRepositoryProvider).logout();
    state = const SignedOut();
  }

  Future<void> _expired(AppFailure f) async {
    if (state is SignedOut) return;
    await ref.read(socketClientProvider).disconnect();
    await ref.read(authRepositoryProvider).clearLocal();
    state = f.isBanned ? Banned(f.message) : const SignedOut(reason: 'نشست شما به پایان رسید. دوباره وارد شوید.');
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

final currentUserIdProvider = Provider<String?>((ref) {
  final s = ref.watch(sessionProvider);
  return switch (s) {
    SignedIn(:final me) => me.id,
    NeedsProfile(:final me) => me.id,
    _ => null,
  };
});
