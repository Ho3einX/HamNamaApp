import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/data/auth_repository.dart';
import '../../features/movies/data/movies_repository.dart';
import '../../features/rooms/data/rooms_repository.dart';
import '../../features/subscriptions/data/subscriptions_repository.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/offline_queue.dart';
import '../network/token_store.dart';
import '../network/transport_session.dart';
import '../realtime/socket_client.dart';
import '../security/device_security.dart';
import '../storage/encrypted_cache.dart';
import '../storage/preferences.dart';
import '../storage/secure_store.dart';
import 'connectivity_service.dart';
import 'installation_id.dart';

/// Overridden in main() after SharedPreferences is loaded.
final preferencesProvider = Provider<Preferences>((ref) => throw UnimplementedError('preferencesProvider not initialised'));

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());
final installationIdProvider = Provider<InstallationId>((ref) => InstallationId(ref.watch(secureStoreProvider)));
final encryptedCacheProvider = Provider<EncryptedCache>((ref) => EncryptedCache(ref.watch(secureStoreProvider)));
final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore(ref.watch(secureStoreProvider)));

final transportSessionProvider = Provider<TransportSession>((ref) {
  final plain = Dio(
    BaseOptions(baseUrl: AppConfig.apiBaseUrl, connectTimeout: const Duration(seconds: 12), receiveTimeout: const Duration(seconds: 15)),
  )..httpClientAdapter = ApiClient.createDio().httpClientAdapter;
  return TransportSession(ref.watch(secureStoreProvider), plain);
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final ids = ref.watch(installationIdProvider);
  return ApiClient(transport: ref.watch(transportSessionProvider), tokens: ref.watch(tokenStoreProvider), installationId: ids.get);
});

final socketClientProvider = Provider<SocketClient>((ref) {
  final s = SocketClient(ref.watch(apiClientProvider));
  ref.onDispose(s.dispose);
  return s;
});

final offlineQueueProvider = Provider<OfflineQueue>((ref) => OfflineQueue(ref.watch(apiClientProvider), ref.watch(encryptedCacheProvider)));
final connectivityProvider = Provider<ConnectivityService>((ref) => ConnectivityService());
final onlineProvider = StreamProvider<bool>((ref) async* {
  final c = ref.watch(connectivityProvider);
  yield await c.isOnline();
  yield* c.onlineChanges;
});

final deviceSecurityProvider = Provider<DeviceSecurity>((ref) => DeviceSecurity());
final deviceRiskProvider = FutureProvider<DeviceRisk>((ref) => ref.watch(deviceSecurityProvider).assess());

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider), ref.watch(secureStoreProvider), ref.watch(encryptedCacheProvider)),
);
final moviesRepositoryProvider = Provider<MoviesRepository>((ref) => MoviesRepository(ref.watch(apiClientProvider), ref.watch(encryptedCacheProvider)));
final mediaRepositoryProvider = Provider<MediaRepository>((ref) => MediaRepository(ref.watch(apiClientProvider)));
final roomsRepositoryProvider = Provider<RoomsRepository>((ref) => RoomsRepository(ref.watch(apiClientProvider)));
final subscriptionsRepositoryProvider = Provider<SubscriptionsRepository>((ref) => SubscriptionsRepository(ref.watch(apiClientProvider)));
