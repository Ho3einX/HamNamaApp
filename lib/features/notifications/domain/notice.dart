/// In-app notification raised from realtime events (join requests, approvals, room ending...).
///
/// Push notifications (FCM/APNs) need a backend sender and device-token registry, which the backend does not
/// provide yet; see docs/BACKEND_GAPS.md. Until then notices are delivered while the app is running.
enum NoticeKind { joinRequest, joinAccepted, joinRejected, kicked, roomEnded, muted, info }

class Notice {
  Notice(this.kind, this.message, {this.route}) : at = DateTime.now();
  final NoticeKind kind;
  final String message;
  final String? route;
  final DateTime at;
}
