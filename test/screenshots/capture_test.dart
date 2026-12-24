// Renders every screen of the app with real data from a running HamNmaBackend (the offline variant is fixture_capture_test.dart) and writes PNGs to
// docs/screenshots/. Not part of the normal test run.
//
//   NO_PROXY=127.0.0.1,localhost flutter test test/screenshots \
//     --dart-define=API_BASE_URL=http://127.0.0.1:3000 --dart-define=RSA_KEY_PINS=<sha256> \
//     --dart-define=SHOTS=true
//
// The only stand-in is the video surface: libmpv cannot run inside the test renderer, so the room's player area
// shows the current title's backdrop with the real player controls drawn on top.
@Tags(['screenshots'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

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
import 'package:hamnama/core/config/app_config.dart';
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
import 'package:hamnama/shared/models/json.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const enabled = bool.fromEnvironment('SHOTS');
const size = Size(390, 844);
const ratio = 2.5;
final outDir = Directory('docs/screenshots');

class _NetOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final c = super.createHttpClient(context);
    c.findProxy = (uri) => HttpClient.findProxyFromEnvironment(uri, environment: Platform.environment);
    return c;
  }
}

/// One signed-in (or signed-out) user with its own isolated storage.
class Acc {
  Acc(this.ns, this.prefs) {
    container = ProviderContainer(overrides: baseOverrides(ns, prefs));
  }
  final String ns;
  final Preferences prefs;
  late final ProviderContainer container;
  T read<T>(ProviderListenable<T> p) => container.read(p);
  String? id;

  Future<void> login(String phone, {String? first, String? last, String avatar = 'preset-01'}) async {
    final auth = read(authRepositoryProvider);
    await auth.sendOtp(phone);
    final r = await auth.verifyOtp(phone, '00000');
    id = r.user.id;
    if (first != null && !r.user.profileDone) await auth.completeProfile(firstName: first, lastName: last, avatarPreset: avatar);
  }

  SocketClient get socket => read(socketClientProvider);
}

List<Override> baseOverrides(String ns, Preferences prefs) => [
  preferencesProvider.overrideWithValue(prefs),
  secureStoreProvider.overrideWithValue(SecureStore(const FlutterSecureStorage(), ns)),
  encryptedCacheProvider.overrideWith((ref) => EncryptedCache(ref.watch(secureStoreProvider), dir: Directory.systemTemp.createTempSync('c$ns'))),
  roomPlayerBuilderProvider.overrideWithValue((fs, toggle) => _PlayerStill(fullscreen: fs, onToggle: toggle)),
];

class _FixedRoom extends RoomController {
  _FixedRoom(this.fixed);
  final RoomState fixed;
  @override
  RoomState build() => fixed;
}

/// Video surface stand-in for the renderer: the backdrop of what is playing + the real control vocabulary.
class _PlayerStill extends ConsumerWidget {
  const _PlayerStill({required this.fullscreen, required this.onToggle});
  final bool fullscreen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(roomControllerProvider.select((s) => s.playback));
    final title = ref.watch(roomControllerProvider.select((s) => s.lastMediaTitle)) ?? '';
    final pos = snap?.positionMs ?? 0;
    final dur = snap?.durationMs ?? 6_300_000;
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_backdrop != null) MediaImage(url: _backdrop!, radius: BorderRadius.zero),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xAA000000), Color(0x33000000), Color(0xCC000000)])),
          ),
          Positioned(
            top: 8,
            right: 12,
            left: 12,
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall?.copyWith(color: Colors.white)),
          ),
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

String? _backdrop;
final _images = <String, Uint8List>{};

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  await load('Vazirmatn', Directory('assets/fonts').listSync().whereType<File>().where((f) => f.path.endsWith('.ttf')).map((f) => f.path).toList());
  final pub = '${Platform.environment['HOME']}/.pub-cache/hosted/pub.dev';
  final lucide = Directory(pub).listSync().whereType<Directory>().firstWhere((d) => d.path.contains('forui_lucide-'));
  await load('packages/forui_lucide/ForuiLucideIcons', ['${lucide.path}/assets/lucide.ttf']);
  final mat = File('${Platform.environment['FLUTTER_ROOT'] ?? '/workspace/tools/flutter-3.50.3'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (mat.existsSync()) await load('MaterialIcons', [mat.path]);
}

Future<void> _fetchImages(Iterable<String> urls) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  final list = urls.where((u) => u.startsWith('http') && !_images.containsKey(u)).toSet().toList();
  for (var i = 0; i < list.length; i += 8) {
    await Future.wait(list.skip(i).take(8).map((u) async {
      try {
        final req = await client.getUrl(Uri.parse(u)).timeout(const Duration(seconds: 15));
        final res = await req.close().timeout(const Duration(seconds: 20));
        if (res.statusCode == 200) _images[u] = Uint8List.fromList(await res.expand((e) => e).toList());
      } catch (_) {}
    }));
  }
  client.close(force: true);
}

Future<void> _wait(WidgetTester t, [int rounds = 10]) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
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
late Acc owner, guest, guest2, visitor, admin;
late Room room;
late List<JoinRequest> pendingRequests;
late List<PlaylistItem> playlist;
late MovieDetails movie;
late String inviteToken;
late String movieId;

Future<RoomState> _roomState() async {
  final r = owner.read(roomsRepositoryProvider);
  final fresh = await r.get(room.id);
  return RoomState(room: fresh, requests: pendingRequests, playlist: playlist, socket: SocketStatus.connected, lastMediaTitle: '${movie.title} · ${movie.labelFor(fresh.playback.mediaId ?? '')}');
}

Future<void> _pumpApp(WidgetTester t, Acc acc, {RoomState? roomState, ThemeMode theme = ThemeMode.dark, bool settle = true}) async {
  HttpOverrides.global = _NetOverrides();
  t.view.physicalSize = size * ratio;
  t.view.devicePixelRatio = ratio;
  final c = ProviderContainer(
    overrides: [
      ...baseOverrides(acc.ns, prefs),
      if (roomState != null) roomControllerProvider.overrideWith(() => _FixedRoom(roomState)),
    ],
  );
  addTearDown(c.dispose);
  await t.runAsync(() => c.read(themeModeProvider.notifier).set(theme));
  await t.pumpWidget(UncontrolledProviderScope(container: c, child: RepaintBoundary(key: _shotKey, child: const HamnamaApp())));
  _current = c;
  if (settle) await _wait(t, 12);
}

late ProviderContainer _current;

Future<void> _go(WidgetTester t, String location, {Object? extra, int rounds = 14}) async {
  _current.read(routerProvider).go(location, extra: extra);
  await _wait(t, rounds);
}

Future<void> _push(WidgetTester t, String location, {int rounds = 14}) async {
  unawaited(_current.read(routerProvider).push(location));
  await _wait(t, rounds);
}

Future<void> _finish(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 5));
  t.view.reset();
}

void main() {
  if (!enabled) {
    test('screenshots disabled (pass --dart-define=SHOTS=true)', () {}, skip: 'SHOTS not set');
    return;
  }

  setUpAll(() async {
    HttpOverrides.global = _NetOverrides();
    outDir.createSync(recursive: true);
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
    await prefs.setBool(Preferences.onboardingDone, false);
    await _loadFonts();

    admin = Acc('admin.', prefs);
    owner = Acc('', prefs); // the app under test uses the default namespace
    guest = Acc('guest.', prefs);
    guest2 = Acc('guest2.', prefs);
    visitor = Acc('visitor.', prefs);
    await admin.login('09120000000', first: 'مدیر');
    await owner.login('09123334401', first: 'سارا', last: 'رحیمی', avatar: 'preset-05');
    await guest.login('09123334402', first: 'علی', last: 'کاظمی', avatar: 'preset-02');
    await guest2.login('09123334403', first: 'نگار', avatar: 'preset-11');
    await visitor.login('09123334404', first: 'رضا', last: 'مرادی', avatar: 'preset-08');

    // plans, payment settings and a premium subscription for the owner (admin API)
    final api = admin.read(apiClientProvider);
    var plans = asJsonList(await api.get<Object?>('/admin/plans'));
    if (plans.isEmpty) {
      const full = {'playlist': true, 'switchMedia': true, 'instantAdd': true, 'roomsPerWeek': null, 'maxPlaylistItems': 20};
      await api.post<Object?>('/admin/plans', body: {'name': 'ماهانه', 'description': 'همه امکانات به مدت یک ماه', 'durationDays': 30, 'price': 149000, 'features': full, 'sortOrder': 1});
      await api.post<Object?>('/admin/plans', body: {'name': 'سه‌ماهه', 'description': 'به‌صرفه‌ترین انتخاب', 'durationDays': 90, 'price': 399000, 'features': full, 'sortOrder': 2});
      await api.post<Object?>('/admin/plans', body: {'name': 'سالانه', 'description': 'یک سال تماشای گروهی بی‌دغدغه', 'durationDays': 365, 'price': 1290000, 'features': full, 'sortOrder': 3});
      plans = asJsonList(await api.get<Object?>('/admin/plans'));
    }
    await api.patch<Object?>('/admin/payments/settings', body: {
      'zarinpalEnabled': true,
      'zarinpalSandbox': true,
      'zarinpalMerchantId': '00000000-0000-0000-0000-000000000000',
      'cardEnabled': true,
      'cardNumber': '6037991234567890',
      'cardHolder': 'هم‌نما',
      'cardBank': 'بانک ملی',
      'cardNote': 'پس از واریز، تصویر رسید را بارگذاری کنید.',
    });
    final mySub = asJson(await owner.read(apiClientProvider).get<Object?>('/subscriptions/me'));
    if (mySub['tier'] != 'paid') await api.post<Object?>('/admin/subscriptions/assign', body: {'userId': owner.id, 'planId': plans.first['id']});

    // catalog
    final movies = owner.read(moviesRepositoryProvider);
    final home = await movies.home(allowCache: false);
    final all = home.sections.expand((s) => s.items).toList();
    movieId = all.first.id;
    movie = await movies.details(movieId);
    final second = await movies.details(all.firstWhere((e) => e.id != movieId).id);
    for (final id in [movieId, all[2].id, all[3].id, all[5].id]) {
      await movies.setFavorite(id, true);
    }
    await movies.rate(movieId, 9);
    final comments = await movies.comments(movieId);
    if (comments.items.length < 3) {
      final c1 = await guest.read(moviesRepositoryProvider).addComment(movieId, 'فیلم‌برداری فوق‌العاده‌ای داشت، حتماً گروهی ببینید.');
      await owner.read(moviesRepositoryProvider).addComment(movieId, 'موافقم! جمعه شب با بچه‌ها دیدیمش.', parentId: c1.id);
      await guest2.read(moviesRepositoryProvider).addComment(movieId, 'پایانش رو انتظار نداشتم 😮');
    }

    // room with members, a pending request, playlist, chat and real playback
    for (final a in [owner, guest, guest2, visitor]) {
      if (await a.read(roomsRepositoryProvider).mine() != null) await a.read(roomsRepositoryProvider).leave();
    }
    final rooms = owner.read(roomsRepositoryProvider);
    final firstMedia = movie.allVariants.first.$1.mediaId;
    room = await rooms.create(name: 'سینمای جمعه‌شب', movieId: movieId, mediaId: firstMedia);
    inviteToken = room.inviteToken!;
    await owner.socket.connect();
    await guest.socket.connect();
    await guest2.socket.connect();
    await Future<void>.delayed(const Duration(seconds: 1));
    await owner.socket.emit('room:join', {'roomId': room.id});
    for (final g in [guest, guest2]) {
      final req = await g.read(roomsRepositoryProvider).requestJoin(inviteToken);
      await rooms.accept(room.id, req.requestId);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await g.socket.emit('room:join', {'roomId': room.id});
    }
    await visitor.read(roomsRepositoryProvider).requestJoin(inviteToken);
    pendingRequests = await rooms.requests(room.id);
    for (final v in second.allVariants.take(2)) {
      await owner.socket.emit('playlist:add', {'roomId': room.id, 'mediaId': v.$1.mediaId});
    }
    playlist = await rooms.playlist(room.id);
    final m1 = asJson(await guest.socket.emit('chat:send', {'roomId': room.id, 'body': 'سلام به همه! صدا برای همه اوکیه؟'}));
    await owner.socket.emit('chat:send', {'roomId': room.id, 'body': 'سلام علی 👋 آره، زیرنویس هم فعاله.', 'replyToId': m1['id']});
    await guest2.socket.emit('chat:send', {'roomId': room.id, 'body': 'من آماده‌ام، شروع کنیم 🍿'});
    await owner.socket.emit('chat:send', {'roomId': room.id, 'body': 'سه، دو، یک... پخش!'});
    await owner.socket.emit('room:play', {'roomId': room.id});
    await Future<void>.delayed(const Duration(seconds: 2));
    await owner.socket.emit('room:seek', {'roomId': room.id, 'positionMs': 1_934_000});
    await Future<void>.delayed(const Duration(milliseconds: 500));

    // a second room the visitor can preview through its invite link
    await visitor.read(roomsRepositoryProvider).leave().catchError((Object _) {});

    // images used by the screens
    _backdrop = movie.backdrop.isNotEmpty ? movie.backdrop : movie.poster;
    await _fetchImages([
      ...all.map((e) => e.poster),
      movie.poster,
      movie.backdrop,
      second.poster,
      second.backdrop,
      ...(await movies.search(movie.title.split(' ').first)).items.map((e) => e.poster),
      ...(await movies.favorites()).items.map((e) => e.poster),
    ]);
    MediaImage.debugImageOverride = (url) => _images[url] == null ? const _Blank() : MemoryImage(_images[url]!);
  });

  tearDownAll(() async {
    for (final a in [owner, guest, guest2]) {
      await a.socket.disconnect();
    }
  });

  testWidgets('signed out: splash, onboarding, phone, otp', (t) async {
    final anon = Acc('anon.', prefs);
    await _pumpApp(t, anon, settle: false);
    await t.pump(const Duration(milliseconds: 700));
    final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: ratio);
      File('${outDir.path}/01_splash.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
    await _wait(t, 12);
    await _capture(t, '02_onboarding');
    await _go(t, Routes.phone);
    await t.enterText(find.byType(EditableText).first, '09123334401');
    await _wait(t, 3);
    await _capture(t, '03_phone');
    await _go(t, Routes.otp, extra: '09123334401');
    await _capture(t, '04_otp');
    await _finish(t);
  });

  testWidgets('profile completion', (t) async {
    final fresh = Acc('fresh.', prefs);
    await t.runAsync(() => fresh.login('09123334405'));
    await _pumpApp(t, fresh);
    await _wait(t, 16);
    await t.enterText(find.byType(EditableText).first, 'مهسا');
    await _wait(t, 4);
    await _capture(t, '05_profile_setup');
    await _finish(t);
  });

  for (final theme in [ThemeMode.dark, ThemeMode.light]) {
    final sfx = theme == ThemeMode.dark ? '' : '_light';
    testWidgets('main tabs ($theme)', (t) async {
      final st = await t.runAsync(_roomState);
      await _pumpApp(t, owner, roomState: st, theme: theme);
      await _go(t, Routes.home, rounds: 20);
      await _capture(t, '10_home$sfx');
      if (theme == ThemeMode.dark) {
        await t.drag(find.byType(CustomScrollView).first, const Offset(0, -700));
        await _wait(t, 6);
        await _capture(t, '11_home_rows');
      }
      await _go(t, '${Routes.search}?q=${Uri.encodeQueryComponent(movie.title.split(' ').first)}', rounds: 20);
      await _capture(t, '12_search$sfx');
      await _go(t, Routes.rooms);
      await _capture(t, '13_rooms$sfx');
      await _go(t, Routes.profile);
      await _capture(t, '14_profile$sfx');
      await _finish(t);
    });

    testWidgets('movie & room ($theme)', (t) async {
      final st = await t.runAsync(_roomState);
      await _pumpApp(t, owner, roomState: st, theme: theme);
      await _go(t, Routes.home);
      await _push(t, Routes.movie(movieId), rounds: 20);
      await _capture(t, '20_movie$sfx');
      if (theme == ThemeMode.dark) {
        await t.drag(find.byType(CustomScrollView).first, const Offset(0, -650));
        await _wait(t, 6);
        await _capture(t, '21_movie_versions');
        await _push(t, Routes.comments(movieId));
        await _capture(t, '22_comments');
      }
      await _go(t, Routes.room, rounds: 16);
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
    final st = await t.runAsync(_roomState);
    await _pumpApp(t, owner, roomState: st);
    await _go(t, Routes.home);
    for (final (route, name) in [
      (Routes.categories, '15_categories'),
      (Routes.favorites, '16_favorites'),
      (Routes.createRoom(movieId), '34_create_room'),
      (Routes.plans, '40_plans'),
      (Routes.payments, '41_payments'),
      (Routes.settings, '50_settings'),
      (Routes.sessions, '51_sessions'),
      (Routes.editProfile, '52_edit_profile'),
    ]) {
      await _push(t, route, rounds: 16);
      await _capture(t, name);
      _current.read(routerProvider).pop();
      await _wait(t, 3);
    }
    final plans = await t.runAsync(() => owner.read(subscriptionsRepositoryProvider).plans());
    await _push(t, Routes.cardToCard(plans!.first.id), rounds: 14);
    await _capture(t, '42_card_to_card');
    await _finish(t);
  });

  testWidgets('invite link (someone outside the room)', (t) async {
    await _pumpApp(t, visitor);
    await _go(t, Routes.invite(inviteToken), rounds: 16);
    await _capture(t, '35_invite');
    await _finish(t);
  });

  test('config', () => expect(AppConfig.apiBaseUrl, isNotEmpty));
}

/// Missing image: renders nothing so the widget's own fallback styling shows (never reaches the disk cache).
class _Blank extends ImageProvider<_Blank> {
  const _Blank();
  @override
  Future<_Blank> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(_Blank key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(Future.error(StateError('no image')));
}
