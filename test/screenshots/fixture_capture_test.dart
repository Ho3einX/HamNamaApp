// Renders the main screens OFFLINE from fixtures (no backend) and writes PNGs to docs/screenshots/.
// Not part of the normal test run.
//
//   NO_PROXY=127.0.0.1,localhost flutter test test/screenshots/fixture_capture_test.dart --dart-define=SHOTS=true
//
// Data sources — nothing here is live backend data:
//  * catalog: the two de-secreted RubyBox fixtures shipped with HamNmaBackend's own tests (test/fixtures/
//    rubybox-movie.json and rubybox-series.json), normalised with the backend's buildDetails() into
//    test/screenshots/fixtures/catalog_details.json. Artwork is fetched from the poster URLs in those fixtures.
//  * users, the room, chat, comments, plans and payments: demo values written in this file.
// The app's real code runs unchanged on top of an ApiClient whose request() answers from these fixtures, and a
// socket that never connects. The video surface is a still of the title's artwork with the real controls drawn on it
// (libmpv cannot run inside the test renderer).
@Tags(['screenshots'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hamnama/app/app.dart';
import 'package:hamnama/app/router/router.dart';
import 'package:hamnama/app/theme/theme_controller.dart';
import 'package:hamnama/app/theme/tokens.dart';
import 'package:hamnama/core/network/api_client.dart';
import 'package:hamnama/core/network/token_store.dart';
import 'package:hamnama/core/network/transport_session.dart';
import 'package:hamnama/core/realtime/socket_client.dart';
import 'package:hamnama/core/services/providers.dart';
import 'package:hamnama/core/storage/encrypted_cache.dart';
import 'package:hamnama/core/storage/preferences.dart';
import 'package:hamnama/core/storage/secure_store.dart';
import 'package:hamnama/core/utils/format.dart';
import 'package:hamnama/core/widgets/buttons.dart';
import 'package:hamnama/core/widgets/media_image.dart';
import 'package:hamnama/features/movies/domain/models.dart';
import 'package:hamnama/features/rooms/domain/models.dart';
import 'package:hamnama/features/rooms/presentation/room_controller.dart';
import 'package:hamnama/features/video_player/presentation/player_providers.dart';
import 'package:hamnama/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const enabled = bool.fromEnvironment('SHOTS');
const size = Size(390, 844);
const ratio = 2.5;
final outDir = Directory('docs/screenshots');

// ---------------------------------------------------------------- fixtures

late final Map<String, dynamic> catalog; // id -> normalised details (from the backend fixtures)
const movieId = '37047';
const seriesId = '8836';
final now = DateTime.now().toUtc();
String ago(Duration d) => now.subtract(d).toIso8601String();

Map<String, dynamic> user(String id, String first, String? last, String preset) => {
  'id': id,
  'firstName': first,
  'lastName': ?last,
  'avatar': {'type': 'preset', 'id': preset},
};

final sara = user('u1', 'سارا', 'رحیمی', 'preset-05');
final ali = user('u2', 'علی', 'کاظمی', 'preset-02');
final negar = user('u3', 'نگار', null, 'preset-11');
final reza = user('u4', 'رضا', 'مرادی', 'preset-08');

Map<String, dynamic> item(String id) {
  final d = catalog[id] as Map<String, dynamic>;
  return {'id': id, 'title': d['title'], 'poster': d['poster'], 'year': d['year'], 'imdb': d['imdb']};
}

String firstMedia(String id) {
  final d = catalog[id] as Map<String, dynamic>;
  final links = d['movieLinks'] as List;
  if (links.isNotEmpty) return (links.first as Map)['mediaId'] as String;
  final ep = ((d['seasons'] as List).first as Map)['episodes'] as List;
  return (((ep.first as Map)['variants'] as List).first as Map)['mediaId'] as String;
}

Map<String, dynamic> roomJson() => {
  'id': 'r1',
  'name': 'سینمای جمعه‌شب',
  'ownerId': 'u1',
  'movieId': movieId,
  'started': true,
  'maxMembers': 10,
  'expiresAfterInactivitySec': 600,
  'members': [
    {...sara, 'isOwner': true, 'joinedAt': ago(const Duration(minutes: 40))},
    {...ali, 'joinedAt': ago(const Duration(minutes: 35))},
    {...negar, 'joinedAt': ago(const Duration(minutes: 30))},
  ],
  'playback': {
    'mediaId': firstMedia(movieId),
    'movieId': movieId,
    'status': 'playing',
    'positionMs': 1934000,
    'rate': 1,
    'anchorAt': now.millisecondsSinceEpoch,
    'version': 7,
    'controllerId': 'u1',
    'durationMs': 5520000,
    'serverTime': now.millisecondsSinceEpoch,
  },
  'createdAt': ago(const Duration(minutes: 40)),
};

/// Answers the app's API calls from the fixtures above. [profileDone]/[inRoom] shape the signed-in account.
class FixtureApi extends ApiClient {
  FixtureApi(SecureStore store, {this.profileDone = true, this.inRoom = true})
    : super(transport: TransportSession(store, Dio()), tokens: TokenStore(store), installationId: () async => 'fixture');
  final bool profileDone;
  final bool inRoom;

  @override
  Future<bool> refreshSession({bool force = false}) async => true;

  @override
  Future<T> request<T>(String method, String path, {Object? data, CancelToken? cancel}) async => _route(method, path, data) as T;

  Object? _route(String method, String path, Object? data) {
    final seg = path.split('/').where((e) => e.isNotEmpty).toList();
    if (method != 'GET' && !path.startsWith('/rooms/invite') && !path.startsWith('/auth/send')) return <String, dynamic>{};
    switch (seg) {
      case ['auth', 'me']:
        return {'id': 'u1', 'phone': '09123334401', 'role': 'USER', 'profileDone': profileDone, 'profile': profileDone ? sara : null, 'createdAt': ago(const Duration(days: 60))};
      case ['auth', 'send-otp'] || ['auth', 'resend-otp']:
        return {'expiresIn': 120, 'cooldown': 60, 'remaining': 2};
      case ['auth', 'sessions']:
        return [
          {'id': 's1', 'current': true, 'ip': '5.120.0.0', 'userAgent': 'Android · هم‌نما 1.0.0', 'createdAt': ago(const Duration(days: 3)), 'lastUsedAt': ago(const Duration(minutes: 1))},
          {'id': 's2', 'current': false, 'ip': '2.180.0.0', 'userAgent': 'iPhone · هم‌نما 1.0.0', 'createdAt': ago(const Duration(days: 20)), 'lastUsedAt': ago(const Duration(days: 2))},
        ];
      case ['users', 'avatars', 'presets']:
        return {'presets': [for (var i = 1; i <= 16; i++) 'preset-${i.toString().padLeft(2, '0')}']};
      case ['movies']:
        return {
          'sections': [
            {'key': 'vige', 'title': 'ویژه', 'items': [item(movieId), item(seriesId)]},
            {'key': 'NewSerie', 'title': 'سریال‌های جدید', 'items': [item(seriesId), item(movieId)]},
            {'key': 'NewMovie', 'title': 'فیلم‌های جدید', 'items': [item(movieId), item(seriesId)]},
          ],
          'genres': {for (final d in catalog.values) ...((d as Map)['genres'] as List)}.toList(),
        };
      case ['movies', 'search']:
        return {'items': [item(movieId), item(seriesId)]};
      case ['movies', 'favorites', 'me']:
        return {
          'items': [
            for (final id in [movieId, seriesId]) {'movieId': id, 'title': item(id)['title'], 'poster': item(id)['poster']},
          ],
          'page': 1,
          'total': 2,
          'pageSize': 30,
        };
      case ['movies', final id, 'comments']:
        return {
          'items': [
            {'id': 'c1', 'body': 'فضای عجیب و رنگی‌اش رو دوست داشتم، گروهی دیدنش کیف داره.', 'createdAt': ago(const Duration(hours: 5)), 'author': ali},
            {'id': 'c2', 'body': 'موافقم! جمعه شب با بچه‌ها دیدیمش.', 'parentId': 'c1', 'createdAt': ago(const Duration(hours: 3)), 'author': sara},
            {'id': 'c3', 'body': 'پایانش رو انتظار نداشتم 😮', 'createdAt': ago(const Duration(hours: 1)), 'author': negar},
          ],
          'page': 1,
          'total': 3,
          'pageSize': 20,
          'movieId': id,
        };
      case ['movies', final id] when catalog.containsKey(id):
        return {
          ...catalog[id] as Map<String, dynamic>,
          'user': {'favorite': id == movieId, 'rating': id == movieId ? 9 : null},
          'community': {'ratingAvg': 9.0, 'ratingCount': 1, 'commentCount': 3},
        };
      case ['subscriptions', 'me']:
        return {
          'tier': 'paid',
          'subscription': {'plan': {'name': 'ماهانه'}, 'startsAt': ago(const Duration(days: 4)), 'endsAt': now.add(const Duration(days: 26)).toIso8601String()},
          'features': {'playlist': true, 'switchMedia': true, 'instantAdd': true, 'roomsPerWeek': null, 'maxPlaylistItems': 20},
          'usage': {'roomsThisWeek': 1, 'roomsPerWeek': null},
        };
      case ['subscriptions', 'plans']:
        const full = {'playlist': true, 'switchMedia': true, 'instantAdd': true, 'roomsPerWeek': null, 'maxPlaylistItems': 20};
        return [
          {'id': 'p1', 'name': 'ماهانه', 'description': 'همه امکانات به مدت یک ماه', 'durationDays': 30, 'price': 149000, 'features': full},
          {'id': 'p2', 'name': 'سه‌ماهه', 'description': 'به‌صرفه‌ترین انتخاب', 'durationDays': 90, 'price': 399000, 'features': full},
          {'id': 'p3', 'name': 'سالانه', 'description': 'یک سال تماشای گروهی بی‌دغدغه', 'durationDays': 365, 'price': 1290000, 'features': full},
        ];
      case ['payments', 'methods']:
        return {
          'zarinpal': true,
          'cardToCard': {'cardNumber': '6037991234567890', 'cardHolder': 'هم‌نما', 'cardBank': 'بانک ملی', 'note': 'پس از واریز، تصویر رسید را بارگذاری کنید.'},
        };
      case ['payments', 'me']:
        return {
          'items': [
            {'id': 'pay1', 'method': 'ZARINPAL', 'status': 'PAID', 'amount': 149000, 'createdAt': ago(const Duration(days: 4)), 'plan': {'name': 'ماهانه'}},
            {'id': 'pay2', 'method': 'CARD_TO_CARD', 'status': 'REJECTED', 'amount': 399000, 'createdAt': ago(const Duration(days: 9)), 'plan': {'name': 'سه‌ماهه'}, 'adminNote': 'رسید خوانا نبود.'},
          ],
          'page': 1,
          'total': 2,
          'pageSize': 20,
        };
      case ['subscriptions', 'history']:
        return {
          'items': [
            {'id': 'h1', 'plan': {'name': 'ماهانه'}, 'startsAt': ago(const Duration(days: 4)), 'endsAt': now.add(const Duration(days: 26)).toIso8601String(), 'source': 'ZARINPAL'},
          ],
          'page': 1,
          'total': 1,
          'pageSize': 20,
        };
      case ['rooms', 'me']:
        return inRoom ? roomJson() : null;
      case ['rooms', 'invite', 'preview']:
        return {
          'id': 'r1',
          'name': 'سینمای جمعه‌شب',
          'owner': sara,
          'movie': {'id': movieId, 'title': item(movieId)['title'], 'poster': item(movieId)['poster']},
          'memberCount': 3,
          'maxMembers': 10,
        };
      case ['rooms', 'r1']:
        return roomJson();
      case ['rooms', 'r1', 'requests']:
        return [
          {'id': 'q1', 'user': reza, 'createdAt': ago(const Duration(minutes: 2))},
        ];
      case ['rooms', 'r1', 'playlist']:
        return playlistJson();
      case ['rooms', 'r1', 'messages']:
        return [
          {'id': 'm1', 'author': ali, 'body': 'سلام به همه! صدا برای همه اوکیه؟', 'createdAt': ago(const Duration(minutes: 9))},
          {'id': 'm2', 'author': sara, 'body': 'سلام علی 👋 آره، دوبله هم فعاله.', 'replyToId': 'm1', 'createdAt': ago(const Duration(minutes: 8))},
          {'id': 'm3', 'author': negar, 'body': 'من آماده‌ام، شروع کنیم 🍿', 'createdAt': ago(const Duration(minutes: 7))},
          {'id': 'm4', 'author': sara, 'body': 'سه، دو، یک... پخش!', 'createdAt': ago(const Duration(minutes: 6))},
        ];
    }
    return <String, dynamic>{};
  }
}

List<Map<String, dynamic>> playlistJson() {
  final s = catalog[seriesId] as Map<String, dynamic>;
  final eps = (((s['seasons'] as List).first as Map)['episodes'] as List).take(2).toList();
  return [
    for (final (i, e) in eps.indexed)
      {
        'id': 'pl$i',
        'movieId': seriesId,
        'mediaId': (((e as Map)['variants'] as List).first as Map)['mediaId'],
        'title': '${s['title']} · فصل ۱ · قسمت ${Fa.digits(i + 1)}',
        'position': i,
      },
  ];
}

/// Socket that never opens: the room state below is fixed, so nothing realtime is needed.
class OfflineSocket extends SocketClient {
  OfflineSocket(super.api);
  @override
  Future<void> connect() async {}
  @override
  Future<dynamic> emit(String event, Map<String, dynamic> data, {Duration timeout = const Duration(seconds: 8)}) async => <String, dynamic>{};
  @override
  Future<void> disconnect() async {}
}

class _FixedRoom extends RoomController {
  _FixedRoom(this.fixed);
  final RoomState fixed;
  @override
  RoomState build() => fixed;
}

RoomState roomState() {
  final room = Room.fromJson(roomJson());
  final d = MovieDetails.fromJson({...catalog[movieId] as Map<String, dynamic>});
  return RoomState(
    room: room,
    requests: [JoinRequest.fromJson({'id': 'q1', 'user': reza, 'createdAt': ago(const Duration(minutes: 2))})],
    playlist: playlistJson().map(PlaylistItem.fromJson).toList(),
    socket: SocketStatus.connected,
    lastMediaTitle: '${d.title} · ${d.labelFor(room.playback.mediaId ?? '')}',
  );
}

// ---------------------------------------------------------------- harness

class _NetOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final c = super.createHttpClient(context);
    c.findProxy = (uri) => HttpClient.findProxyFromEnvironment(uri, environment: Platform.environment);
    return c;
  }
}

final _images = <String, Uint8List>{};
String? _still;

List<Override> overrides(String ns, Preferences prefs, {bool profileDone = true, bool inRoom = true, RoomState? room}) {
  final store = SecureStore(const FlutterSecureStorage(), ns);
  return [
    preferencesProvider.overrideWithValue(prefs),
    secureStoreProvider.overrideWithValue(store),
    encryptedCacheProvider.overrideWith((ref) => EncryptedCache(ref.watch(secureStoreProvider), dir: Directory.systemTemp.createTempSync('fx$ns'))),
    apiClientProvider.overrideWith((ref) => FixtureApi(store, profileDone: profileDone, inRoom: inRoom)),
    socketClientProvider.overrideWith((ref) => OfflineSocket(ref.watch(apiClientProvider))),
    roomPlayerBuilderProvider.overrideWithValue((fs, toggle) => _PlayerStill(fullscreen: fs, onToggle: toggle)),
    if (room != null) roomControllerProvider.overrideWith(() => _FixedRoom(room)),
  ];
}

class _PlayerStill extends ConsumerWidget {
  const _PlayerStill({required this.fullscreen, required this.onToggle});
  final bool fullscreen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(roomControllerProvider.select((s) => s.playback));
    final title = ref.watch(roomControllerProvider.select((s) => s.lastMediaTitle)) ?? '';
    final pos = snap?.positionMs ?? 0;
    final dur = snap?.durationMs ?? 5520000;
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_still != null) MediaImage(url: _still!, radius: BorderRadius.zero, alignment: const Alignment(0, -.3)),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xAA000000), Color(0x33000000), Color(0xCC000000)])),
          ),
          Positioned(top: 8, right: 12, left: 12, child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall?.copyWith(color: Colors.white))),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleIconButton(icon: FLucideIcons.rotateCw, tooltip: '۱۰ ثانیه جلو', onPressed: () {}, filled: false, color: Colors.white),
                const SizedBox(width: 20),
                CircleIconButton(icon: snap?.isPlaying == true ? FLucideIcons.pause : FLucideIcons.play, tooltip: 'پخش', size: 60, onPressed: () {}),
                const SizedBox(width: 20),
                CircleIconButton(icon: FLucideIcons.rotateCcw, tooltip: '۱۰ ثانیه عقب', onPressed: () {}, filled: false, color: Colors.white),
              ],
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 4,
            child: Row(
              children: [
                Text(Fa.duration(Duration(milliseconds: pos)), style: context.text.labelSmall?.copyWith(color: Colors.white)),
                Expanded(child: SeekBar(positionMs: pos, durationMs: dur, bufferedMs: pos + 240000, enabled: true, onChanged: (_) {}, onChangeEnd: (_) {})),
                Text(Fa.duration(Duration(milliseconds: dur)), style: context.text.labelSmall?.copyWith(color: Colors.white)),
                IconButton(onPressed: onToggle, icon: Icon(fullscreen ? FLucideIcons.minimize : FLucideIcons.maximize, color: Colors.white, size: 20)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  await load('Vazirmatn', Directory('assets/fonts').listSync().whereType<File>().where((f) => f.path.endsWith('.ttf')).map((f) => f.path).toList());
  final caches = [Platform.environment['PUB_CACHE'], '${Platform.environment['HOME']}/.pub-cache'].whereType<String>();
  for (final c in caches) {
    final pub = Directory('$c/hosted/pub.dev');
    if (!pub.existsSync()) continue;
    final lucide = pub.listSync().whereType<Directory>().where((d) => d.path.contains('forui_lucide-')).firstOrNull;
    if (lucide != null) {
      await load('packages/forui_lucide/ForuiLucideIcons', ['${lucide.path}/assets/lucide.ttf']);
      break;
    }
  }
  final mat = File('${Platform.environment['FLUTTER_ROOT'] ?? '/workspace/tools/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (mat.existsSync()) await load('MaterialIcons', [mat.path]);
}

Future<void> _fetchImages(Iterable<String> urls) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  for (final u in urls.toSet()) {
    try {
      final req = await client.getUrl(Uri.parse(u)).timeout(const Duration(seconds: 15));
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) _images[u] = Uint8List.fromList(await res.expand((e) => e).toList());
    } catch (_) {}
  }
  client.close(force: true);
}

Future<void> _wait(WidgetTester t, [int rounds = 10]) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

final _shotKey = GlobalKey();

Future<void> _capture(WidgetTester t, String name) async {
  await _wait(t, 4);
  if (t.takeException() case final Object e) {
    // ignore: avoid_print
    print('[$name] widget exception: $e');
  }
  final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: ratio);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${outDir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('captured $name');
}

late Preferences prefs;
late ProviderContainer _current;

Future<void> _pumpApp(WidgetTester t, List<Override> o, {ThemeMode theme = ThemeMode.dark, bool settle = true, Size? viewSize}) async {
  HttpOverrides.global = _NetOverrides();
  t.view.physicalSize = (viewSize ?? size) * ratio;
  t.view.devicePixelRatio = ratio;
  final c = ProviderContainer(overrides: o);
  addTearDown(c.dispose);
  await t.runAsync(() => c.read(themeModeProvider.notifier).set(theme));
  await t.pumpWidget(UncontrolledProviderScope(container: c, child: RepaintBoundary(key: _shotKey, child: const HamnamaApp())));
  _current = c;
  if (settle) await _wait(t, 12);
}

Future<void> _go(WidgetTester t, String location, {Object? extra, int rounds = 12}) async {
  _current.read(routerProvider).go(location, extra: extra);
  await _wait(t, rounds);
}

Future<void> _push(WidgetTester t, String location, {int rounds = 12}) async {
  unawaited(_current.read(routerProvider).push(location));
  await _wait(t, rounds);
}

Future<void> _finish(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 5));
  t.view.reset();
}

Future<void> _signIn(String ns) async {
  final s = SecureStore(const FlutterSecureStorage(), ns);
  await s.write(SecureStore.accessToken, 'fixture');
  await s.write(SecureStore.refreshToken, 'fixture');
  await s.write(SecureStore.userId, 'u1');
}

void main() {
  if (!enabled) {
    test('fixture screenshots disabled (pass --dart-define=SHOTS=true)', () {}, skip: 'SHOTS not set');
    return;
  }

  setUpAll(() async {
    HttpOverrides.global = _NetOverrides();
    outDir.createSync(recursive: true);
    catalog = (jsonDecode(File('test/screenshots/fixtures/catalog_details.json').readAsStringSync()) as Map).cast<String, dynamic>();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    PackageInfo.setMockInitialValues(appName: 'هم‌نما', packageName: 'ir.hamnama.app', version: '1.0.0', buildNumber: '1', buildSignature: '');
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('com.llfbandit.app_links/messages'), (_) async => null);
    m.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/connectivity'), (_) async => ['wifi']);
    m.setMockMethodCallHandler(const MethodChannel('ir.hamnama/security'), (c) async => switch (c.method) {
      'assess' => {'signals': <String>[], 'signatureOk': true},
      'isCaptured' => false,
      _ => null,
    });
    for (final ch in ['com.llfbandit.app_links/events', 'dev.fluttercommunity.plus/connectivity_status', 'ir.hamnama/capture']) {
      m.setMockStreamHandler(EventChannel(ch), MockStreamHandler.inline(onListen: (_, _) {}));
    }
    prefs = await Preferences.create();
    await prefs.setBool(Preferences.onboardingDone, true);
    await _loadFonts();
    await _signIn('demo.');
    await _signIn('fresh.');
    await _signIn('visitor.');
    final posters = [for (final d in catalog.values) (d as Map)['poster'] as String];
    await _fetchImages(posters);
    _still = (catalog[movieId] as Map)['thumbnail'] as String;
    MediaImage.debugImageOverride = (url) => _images[url] == null ? const _Blank() : MemoryImage(_images[url]!);
  });

  testWidgets('signed out: splash, onboarding, phone, otp', (t) async {
    await prefs.setBool(Preferences.onboardingDone, false);
    await _pumpApp(t, overrides('anon.', prefs), settle: false);
    await t.pump(const Duration(milliseconds: 700));
    final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: ratio);
      File('${outDir.path}/01_splash.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
    await _wait(t, 12);
    await _capture(t, '02_onboarding');
    await prefs.setBool(Preferences.onboardingDone, true);
    await _go(t, Routes.phone);
    await t.enterText(find.byType(EditableText).first, '09123334401');
    await _wait(t, 3);
    await _capture(t, '03_phone');
    await _go(t, Routes.otp, extra: '09123334401');
    await _capture(t, '04_otp');
    await _finish(t);
  });

  testWidgets('profile completion', (t) async {
    await _pumpApp(t, overrides('fresh.', prefs, profileDone: false, inRoom: false));
    await _wait(t, 10);
    await t.enterText(find.byType(EditableText).first, 'مهسا');
    await _wait(t, 4);
    await _capture(t, '05_profile_setup');
    await _finish(t);
  });

  testWidgets('tablet layout (responsive)', (t) async {
    await _pumpApp(t, overrides('demo.', prefs, room: roomState()), viewSize: const Size(1180, 820));
    await _go(t, Routes.home, rounds: 16);
    await _capture(t, '60_tablet_home');
    await _go(t, Routes.profile);
    await _capture(t, '61_tablet_profile');
    await _push(t, Routes.movie(movieId), rounds: 14);
    await _capture(t, '62_tablet_movie');
    await _finish(t);
  });

  for (final theme in [ThemeMode.dark, ThemeMode.light]) {
    final sfx = theme == ThemeMode.dark ? '' : '_light';
    testWidgets('main tabs ($theme)', (t) async {
      await _pumpApp(t, overrides('demo.', prefs, room: roomState()), theme: theme);
      await _go(t, Routes.home, rounds: 16);
      await _capture(t, '10_home$sfx');
      if (theme == ThemeMode.dark) {
        await t.drag(find.byType(CustomScrollView).first, const Offset(0, -620));
        await _wait(t, 6);
        await _capture(t, '11_home_rows');
      }
      await _go(t, '${Routes.search}?q=${Uri.encodeQueryComponent('افسار')}', rounds: 14);
      await _capture(t, '12_search$sfx');
      await _go(t, Routes.rooms);
      await _capture(t, '13_rooms$sfx');
      await _go(t, Routes.profile);
      await _capture(t, '14_profile$sfx');
      await _finish(t);
    });

    testWidgets('movie & room ($theme)', (t) async {
      await _pumpApp(t, overrides('demo.', prefs, room: roomState()), theme: theme);
      await _go(t, Routes.home);
      await _push(t, Routes.movie(movieId), rounds: 14);
      await _capture(t, '20_movie$sfx');
      if (theme == ThemeMode.dark) {
        await t.drag(find.byType(CustomScrollView).first, const Offset(0, -620));
        await _wait(t, 6);
        await _capture(t, '21_movie_versions');
        await _push(t, Routes.movie(seriesId), rounds: 14);
        await _capture(t, '23_series');
        await _push(t, Routes.comments(movieId));
        await _capture(t, '22_comments');
      }
      await _go(t, Routes.room, rounds: 14);
      await _capture(t, '30_room_chat$sfx');
      if (theme == ThemeMode.dark) {
        for (final (label, name) in [('اعضا', '31_room_members'), ('صف پخش', '32_room_playlist'), ('اتاق', '33_room_info')]) {
          final tab = find.text(label);
          if (tab.evaluate().isNotEmpty) {
            await t.tap(tab.first);
            await _wait(t, 6);
            await _capture(t, name);
          }
        }
      }
      await _finish(t);
    });
  }

  testWidgets('secondary screens', (t) async {
    await _pumpApp(t, overrides('demo.', prefs, room: roomState()));
    await _go(t, Routes.home);
    for (final (route, name) in [
      (Routes.categories, '15_categories'),
      (Routes.favorites, '16_favorites'),
      (Routes.createRoom(movieId), '34_create_room'),
      (Routes.plans, '40_plans'),
      (Routes.payments, '41_payments'),
      (Routes.cardToCard('p1'), '42_card_to_card'),
      (Routes.settings, '50_settings'),
      (Routes.sessions, '51_sessions'),
      (Routes.editProfile, '52_edit_profile'),
    ]) {
      await _push(t, route, rounds: 12);
      await _capture(t, name);
      _current.read(routerProvider).pop();
      await _wait(t, 3);
    }
    await _finish(t);
  });

  testWidgets('invite link (someone outside the room)', (t) async {
    await _pumpApp(t, overrides('visitor.', prefs, inRoom: false));
    await _go(t, Routes.invite('a' * 43), rounds: 12);
    await _capture(t, '35_invite');
    await _finish(t);
  });
}

/// Missing image: renders nothing so the widget's own fallback styling shows.
class _Blank extends ImageProvider<_Blank> {
  const _Blank();
  @override
  Future<_Blank> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(_Blank key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(Future.error(StateError('no image')));
}
