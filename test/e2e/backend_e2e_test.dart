// End-to-end test against a running HamNmaBackend (real Postgres + Redis), exercising the exact production client
// code: RSA handshake with key pinning, AES-GCM envelopes, OTP login, token refresh, re-keying, encrypted Socket.IO,
// rooms, join requests, owner-only commands, chat and room erasure.
//
// Run:  HAMNMA_E2E_URL=http://127.0.0.1:3000 flutter test test/e2e
// (backend in development mode with OTP_DEV_FIXED=true, so the code is 00000; never enabled in production)
@Tags(['e2e'])
library;

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/core/errors/app_failure.dart';
import 'package:hampardeh/core/network/api_client.dart';
import 'package:hampardeh/core/network/token_store.dart';
import 'package:hampardeh/core/network/transport_session.dart';
import 'package:hampardeh/core/realtime/socket_client.dart';
import 'package:hampardeh/core/services/installation_id.dart';
import 'package:hampardeh/core/storage/encrypted_cache.dart';
import 'package:hampardeh/core/storage/secure_store.dart';
import 'package:hampardeh/features/authentication/data/auth_repository.dart';
import 'package:hampardeh/features/movies/data/movies_repository.dart';
import 'package:hampardeh/features/rooms/data/rooms_repository.dart';
import 'package:hampardeh/features/rooms/domain/models.dart';
import 'package:hampardeh/shared/models/json.dart';
import 'package:package_info_plus/package_info_plus.dart';

final base = Platform.environment['HAMNMA_E2E_URL'];

class Account {
  Account(this.name, String pin) {
    store = SecureStore(const FlutterSecureStorage(), '$name.');
    final plain = Dio(BaseOptions(baseUrl: base!));
    transport = TransportSession(store, plain, pins: [pin]);
    tokens = TokenStore(store);
    final ids = InstallationId(store);
    api = ApiClient(
      transport: transport,
      tokens: tokens,
      installationId: ids.get,
      dio: Dio(BaseOptions(baseUrl: base!, validateStatus: (_) => true, contentType: Headers.jsonContentType)),
    );
    cache = EncryptedCache(store, dir: Directory.systemTemp.createTempSync(name));
    auth = AuthRepository(api, store, cache);
    rooms = RoomsRepository(api);
    movies = MoviesRepository(api, cache);
    socket = SocketClient(api, baseUrl: base);
    socket.events.listen(events.add);
  }

  final String name;
  late final SecureStore store;
  late final TransportSession transport;
  late final TokenStore tokens;
  late final ApiClient api;
  late final EncryptedCache cache;
  late final AuthRepository auth;
  late final RoomsRepository rooms;
  late final MoviesRepository movies;
  late final SocketClient socket;
  final events = <RealtimeEvent>[];

  Future<RealtimeEvent> waitFor(String event, {bool Function(dynamic d)? where, Duration timeout = const Duration(seconds: 10)}) async {
    final end = DateTime.now().add(timeout);
    var seen = 0;
    while (DateTime.now().isBefore(end)) {
      for (; seen < events.length; seen++) {
        final e = events[seen];
        if (e.name == event && (where == null || where(e.data))) {
          events.removeAt(seen);
          return e;
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    throw TimeoutException('no $event for $name');
  }
}

Future<Account> login(String name, String phone, String pin) async {
  final a = Account(name, pin);
  await a.auth.sendOtp(phone).catchError((Object e) {
    if (e is AppFailure && e.code == 'OTP_COOLDOWN') return const OtpSent(expiresIn: 0, resendIn: 0);
    throw e;
  });
  final r = await a.auth.verifyOtp(phone, '00000');
  expect(a.transport.isBound, isTrue);
  if (!r.user.profileDone) {
    final me = await a.auth.completeProfile(firstName: name, avatarPreset: 'preset-03');
    expect(me.profileDone, isTrue);
  }
  return a;
}

void main() {
  if (base == null) {
    test('e2e skipped (set HAMNMA_E2E_URL)', () {}, skip: 'HAMNMA_E2E_URL not set');
    return;
  }
  late String pin;
  late Account owner;
  late Account guest;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(appName: 'هم‌پرده', packageName: 'ir.hampardeh.hampardeh', version: '1.0.0', buildNumber: '1', buildSignature: '');
    final r = await Dio(BaseOptions(baseUrl: base!)).get<Map<String, dynamic>>('/crypto/public-key');
    pin = (r.data!['data'] as Map)['sha256'] as String;
  });

  test('transport refuses a server key that does not match the pin', () async {
    final s = TransportSession(SecureStore(const FlutterSecureStorage(), 'x.'), Dio(BaseOptions(baseUrl: base!)), pins: ['AAAA']);
    await expectLater(s.handshake(), throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'KEY_PIN_MISMATCH')));
  });

  test('wrong OTP is rejected, then login + profile over the encrypted channel', () async {
    final a = Account('probe', pin);
    await a.auth.sendOtp('09121110003').catchError((Object e) => const OtpSent(expiresIn: 0, resendIn: 0));
    await expectLater(a.auth.verifyOtp('09121110003', '12345'), throwsA(isA<AppFailure>()));
    owner = await login('owner', '09121110001', pin);
    guest = await login('guest', '09121110002', pin);
    final me = await owner.auth.me();
    expect(me.phone, '09121110001');
    expect(me.profile!.avatar!.presetId, 'preset-03');
  });

  test('refresh rotation keeps the session-bound key; re-keying re-binds through refresh', () async {
    final oldRefresh = await owner.tokens.refreshToken();
    expect(await owner.api.refreshSession(), isTrue);
    expect(await owner.tokens.refreshToken(), isNot(oldRefresh));
    expect((await owner.auth.me()).phone, '09121110001');
    // simulate an expired transport key: new handshake (unbound) -> ApiClient must re-bind via refresh and retry
    await owner.transport.reset();
    await owner.transport.handshake();
    expect(owner.transport.isBound, isFalse);
    expect((await owner.auth.me()).phone, '09121110001');
    expect(owner.transport.isBound, isTrue);
  });

  test('sessions list marks the current device', () async {
    final s = await owner.auth.sessions();
    expect(s.where((e) => e.current), isNotEmpty);
  });

  test('encrypted socket: clock ping, rooms, join request, accept, chat, owner-only playback, erase', () async {
    await owner.socket.connect();
    await guest.socket.connect();
    await owner.waitFor('_connected');
    await guest.waitFor('_connected');
    final pong = asJson(await owner.socket.emit('time:ping', {'t0': 1}));
    expect(pong['t0'], 1);

    // clean slate from earlier runs
    for (final a in [owner, guest]) {
      if (await a.rooms.mine() != null) await a.rooms.leave();
    }

    String movieId;
    try {
      final home = await owner.movies.home(allowCache: false);
      movieId = home.sections.first.items.first.id;
    } on AppFailure catch (f) {
      markTestSkipped('RubyBox upstream not reachable from this environment (${f.code}); room flow not exercised');
      return;
    }
    final room = await owner.rooms.create(name: 'اتاق آزمایشی', movieId: movieId);
    expect(room.inviteToken, isNotNull);
    expect(room.members.single.isOwner, isTrue);
    await owner.socket.emit('room:join', {'roomId': room.id}); // same as RoomController.create

    final preview = await guest.rooms.preview(room.inviteToken!);
    expect(preview.roomId, room.id);
    final req = await guest.rooms.requestJoin(room.inviteToken!);
    final evt = await owner.waitFor('room:join_request');
    expect(asJson(evt.data)['requestId'], req.requestId);

    // a member cannot accept requests or control playback (enforced by the server)
    await expectLater(guest.rooms.accept(room.id, req.requestId), throwsA(isA<AppFailure>()));

    await owner.rooms.accept(room.id, req.requestId);
    await guest.waitFor('room:join_accepted');
    final joined = Room.fromJson(asJson(await guest.socket.emit('room:join', {'roomId': room.id})));
    expect(joined.members.length, 2);

    await expectLater(guest.socket.emit('room:play', {'roomId': room.id}), throwsA(isA<AppFailure>()));

    // chat round trip
    final sent = asJson(await guest.socket.emit('chat:send', {'roomId': room.id, 'body': 'سلام 👋'}));
    final got = await owner.waitFor('chat:message', where: (d) => asJson(d)['id'] == sent['id']);
    expect(asJson(got.data)['body'], 'سلام 👋');
    final history = await owner.rooms.messages(room.id);
    expect(history.any((m) => m.id == sent['id']), isTrue);

    // owner renames; everybody hears it
    await owner.rooms.rename(room.id, 'اتاق جمعه');
    await guest.waitFor('room:updated');

    // stale command is refused with STALE_STATE (version-aware updates)
    final snap = PlaybackSnapshot.fromJson(asJson(await owner.socket.emit('room:sync_request', {'roomId': room.id})));
    await expectLater(
      owner.socket.emit('room:restart', {'roomId': room.id, 'baseVersion': snap.version + 5}),
      throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'STALE_STATE')),
    );

    // closing erases the room for everyone
    await owner.rooms.close(room.id);
    await guest.waitFor('room:expired');
    expect(await guest.rooms.mine(), isNull);
    await expectLater(owner.rooms.get(room.id), throwsA(isA<AppFailure>()));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('logout revokes the session server-side', () async {
    await guest.socket.disconnect();
    final at = await guest.tokens.accessToken();
    await guest.auth.logout();
    expect(await guest.tokens.accessToken(), isNull);
    final probe = await Dio(BaseOptions(baseUrl: base!, validateStatus: (_) => true)).get<dynamic>('/auth/me', options: Options(headers: {'Authorization': 'Bearer $at'}));
    expect(probe.statusCode, anyOf(401, 400, 403));
  });
}
