import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/features/movies/domain/models.dart';
import 'package:hampardeh/features/rooms/domain/models.dart';
import 'package:hampardeh/features/subscriptions/domain/models.dart';
import 'package:hampardeh/shared/models/json.dart';

void main() {
  test('movie details: series with seasons/episodes/variants and user/community blocks', () {
    final d = MovieDetails.fromJson({
      'id': '8836',
      'title': 'سریال',
      'type': 'series',
      'genres': ['درام'],
      'seasons': [
        {
          'season': 1,
          'mode': 'soft',
          'modeLabel': 'زیرنویس',
          'qualities': ['720'],
          'episodes': [
            {
              'number': 1,
              'label': 'قسمت 1',
              'qualities': ['720'],
              'variants': [
                {'mediaId': '8836.11.abcdefghijklmnopqrstuv', 'name': 'x', 'quality': '720', 'size': '400MB', 'container': 'mkv', 'mode': 'soft', 'modeLabel': 'زیرنویس', 'subtitle': 'embedded', 'audio': 'original'},
              ],
            },
          ],
        },
      ],
      'movieLinks': [],
      'user': {'favorite': true, 'rating': 8},
      'community': {'ratingAvg': 7.5, 'ratingCount': 2, 'commentCount': 3},
    });
    expect(d.isSeries, isTrue);
    expect(d.favorite, isTrue);
    expect(d.myRating, 8);
    expect(d.ratingAvg, 7.5);
    expect(d.allVariants.length, 1);
    expect(d.labelFor('8836.11.abcdefghijklmnopqrstuv'), contains('قسمت 1'));
    expect(d.labelFor('unknown'), 'سریال');
  });

  test('room view, members and private-only invite token', () {
    final r = Room.fromJson({
      'id': 'r1',
      'name': 'اتاق',
      'visibility': 'private',
      'ownerId': 'u1',
      'movieId': '1',
      'started': false,
      'maxMembers': 10,
      'expiresAfterInactivitySec': 600,
      'members': [
        {'id': 'u1', 'firstName': 'علی', 'lastName': null, 'avatar': {'type': 'preset', 'id': 'preset-02'}, 'isOwner': true, 'chatMuted': false},
        {'id': 'u2', 'firstName': 'سارا', 'avatar': {'type': 'custom', 'version': 3}, 'isOwner': false, 'chatMuted': true},
      ],
      'playback': {'mediaId': null, 'movieId': '1', 'status': 'idle', 'positionMs': 0, 'rate': 1, 'anchorAt': 1, 'version': 0, 'controllerId': 'u1', 'durationMs': null, 'serverTime': 2},
      'inviteToken': 'AbCdEfGhIjKlMnOpQrStUvWx',
    });
    expect(r.isOwner('u1'), isTrue);
    expect(r.members[1].chatMuted, isTrue);
    expect(r.members[1].user.avatar!.custom, isTrue);
    expect(r.members[0].user.avatar!.presetId, 'preset-02');
    expect(r.playback.status, PlaybackStatus.idle);
    expect(r.inviteToken, isNotNull);
  });

  test('chat message and paged payloads', () {
    final m = ChatMessage.fromJson({'id': 'm', 'author': {'id': 'u', 'firstName': 'a'}, 'body': null, 'deleted': true, 'createdAt': '2026-01-01T00:00:00Z'});
    expect(m.deleted, isTrue);
    expect(m.body, isNull);
    final p = Paged.fromJson({'items': [{'x': 1}], 'page': 1, 'pageSize': 1, 'total': 3}, (j) => j['x']);
    expect(p.hasMore, isTrue);
  });

  test('subscription entitlements are read from the backend, never assumed', () {
    final s = MySubscription.fromJson({
      'tier': 'free',
      'subscription': null,
      'features': {'playlist': false, 'switchMedia': false, 'instantAdd': false, 'roomsPerWeek': 3, 'maxPlaylistItems': 0},
      'usage': {'roomsThisWeek': 1, 'roomsPerWeek': 3},
    });
    expect(s.isPaid, isFalse);
    expect(s.features.playlist, isFalse);
    expect(s.roomsPerWeek, 3);
    expect(Features.fromJson(null).playlist, isFalse); // missing -> most restrictive
    final pm = PaymentMethods.fromJson({'zarinpal': true, 'cardToCard': null});
    expect(pm.cardToCard, isNull);
  });
}
