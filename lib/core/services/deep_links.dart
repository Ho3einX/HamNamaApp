import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// Parses invitation links. Accepted forms:
///  * `https://<DEEP_LINK_HOST>/room/<token>` (Android App Links / iOS Universal Links)
///  * `hampardeh://room/<token>` (custom-scheme fallback)
/// Possession of a link only lets the signed-in user *request* to join; the backend validates everything.
abstract final class InviteLinks {
  static final _token = RegExp(r'^[A-Za-z0-9_-]{20,64}$');

  static String? tokenFrom(Uri uri) {
    List<String> seg;
    if (uri.scheme == AppConfig.deepLinkScheme) {
      seg = [uri.host, ...uri.pathSegments].where((s) => s.isNotEmpty).toList();
    } else if (uri.scheme == 'https' && (uri.host == AppConfig.deepLinkHost || uri.host == 'www.${AppConfig.deepLinkHost}')) {
      seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    } else {
      return null;
    }
    if (seg.length == 2 && seg[0] == 'room' && _token.hasMatch(seg[1])) return seg[1];
    return null;
  }

  static bool isValidToken(String t) => _token.hasMatch(t);
}

/// The invite waiting to be opened (survives the login flow; cleared once handled).
class PendingInvite extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? token) => state = token;
  String? take() {
    final t = state;
    state = null;
    return t;
  }
}

final pendingInviteProvider = NotifierProvider<PendingInvite, String?>(PendingInvite.new);

/// Listens for links while the app is cold-started or already running.
class DeepLinkService {
  DeepLinkService(this._ref, [AppLinks? links]) : _links = links ?? AppLinks();
  final Ref _ref;
  final AppLinks _links;
  StreamSubscription<Uri>? _sub;

  void start() {
    _sub ??= _links.uriLinkStream.listen(_handle, onError: (_) {});
  }

  void _handle(Uri uri) {
    final t = InviteLinks.tokenFrom(uri);
    if (t != null) _ref.read(pendingInviteProvider.notifier).set(t);
  }

  void dispose() => _sub?.cancel();
}

final deepLinkServiceProvider = Provider<DeepLinkService>((ref) {
  final s = DeepLinkService(ref)..start();
  ref.onDispose(s.dispose);
  return s;
});
