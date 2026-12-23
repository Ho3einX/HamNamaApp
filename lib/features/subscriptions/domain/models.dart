import '../../../shared/models/json.dart';

/// Entitlements are always decided by the backend; the app only displays them.
class Features {
  const Features({required this.playlist, required this.switchMedia, required this.instantAdd, required this.roomsPerWeek, required this.maxPlaylistItems});
  final bool playlist;
  final bool switchMedia;
  final bool instantAdd;
  final int? roomsPerWeek;
  final int maxPlaylistItems;

  factory Features.fromJson(Object? raw) {
    final j = asJson(raw);
    return Features(
      playlist: boolean(j['playlist']),
      switchMedia: boolean(j['switchMedia']),
      instantAdd: boolean(j['instantAdd']),
      roomsPerWeek: intOrNull(j['roomsPerWeek']),
      maxPlaylistItems: integer(j['maxPlaylistItems']),
    );
  }

  /// Human readable list for plan cards.
  List<String> describe() => [
    roomsPerWeek == null ? 'ساخت اتاق نامحدود' : 'ساخت $roomsPerWeek اتاق در هفته',
    if (playlist) 'صف پخش تا $maxPlaylistItems مورد' else 'بدون صف پخش',
    if (switchMedia) 'تعویض فیلم وسط تماشا',
    if (instantAdd) 'افزودن فوری به اتاق',
  ];
}

class Plan {
  const Plan({required this.id, required this.name, required this.description, required this.durationDays, required this.price, required this.currency, required this.features});
  final String id;
  final String name;
  final String? description;
  final int durationDays;
  final int price;
  final String currency;
  final Features features;

  factory Plan.fromJson(Json j) => Plan(
    id: str(j['id']),
    name: str(j['name']),
    description: strOrNull(j['description']),
    durationDays: integer(j['durationDays']),
    price: integer(j['price']),
    currency: str(j['currency'], 'IRT'),
    features: Features.fromJson(j['features']),
  );
}

class MySubscription {
  const MySubscription({required this.isPaid, required this.planName, required this.startsAt, required this.endsAt, required this.features, required this.roomsThisWeek, required this.roomsPerWeek});
  final bool isPaid;
  final String? planName;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final Features features;
  final int roomsThisWeek;
  final int? roomsPerWeek;

  int? get daysLeft => endsAt?.difference(DateTime.now()).inDays;

  factory MySubscription.fromJson(Object? raw) {
    final j = asJson(raw);
    final sub = asJson(j['subscription']);
    final usage = asJson(j['usage']);
    return MySubscription(
      isPaid: j['tier'] == 'paid',
      planName: strOrNull(asJson(sub['plan'])['name']),
      startsAt: date(sub['startsAt']),
      endsAt: date(sub['endsAt']),
      features: Features.fromJson(j['features']),
      roomsThisWeek: integer(usage['roomsThisWeek']),
      roomsPerWeek: intOrNull(usage['roomsPerWeek']),
    );
  }
}

class SubscriptionHistoryItem {
  const SubscriptionHistoryItem({required this.id, required this.planName, required this.startsAt, required this.endsAt, required this.source});
  final String id;
  final String planName;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String source;

  factory SubscriptionHistoryItem.fromJson(Json j) => SubscriptionHistoryItem(
    id: str(j['id']),
    planName: str(asJson(j['plan'])['name']),
    startsAt: date(j['startsAt']),
    endsAt: date(j['endsAt']),
    source: str(j['source']),
  );
}

class CardToCardInfo {
  const CardToCardInfo({required this.cardNumber, this.cardHolder, this.cardBank, this.note});
  final String cardNumber;
  final String? cardHolder;
  final String? cardBank;
  final String? note;
}

class PaymentMethods {
  const PaymentMethods({required this.zarinpal, this.cardToCard});
  final bool zarinpal;
  final CardToCardInfo? cardToCard;

  factory PaymentMethods.fromJson(Object? raw) {
    final j = asJson(raw);
    final c = j['cardToCard'] is Map ? asJson(j['cardToCard']) : null;
    return PaymentMethods(
      zarinpal: boolean(j['zarinpal']),
      cardToCard: c == null
          ? null
          : CardToCardInfo(cardNumber: str(c['cardNumber']), cardHolder: strOrNull(c['cardHolder']), cardBank: strOrNull(c['cardBank']), note: strOrNull(c['note'])),
    );
  }
}

class PaymentRecord {
  const PaymentRecord({required this.id, required this.method, required this.status, required this.amount, this.createdAt, this.planName, this.adminNote});
  final String id;
  final String method;
  final String status;
  final int amount;
  final DateTime? createdAt;
  final String? planName;
  final String? adminNote;

  String get statusLabel => switch (status) {
    'PAID' => 'پرداخت‌شده',
    'PENDING' => 'در انتظار بررسی',
    'FAILED' => 'ناموفق',
    'REJECTED' => 'ردشده',
    'CANCELED' || 'CANCELLED' => 'لغوشده',
    _ => status,
  };

  factory PaymentRecord.fromJson(Json j) => PaymentRecord(
    id: str(j['id']),
    method: str(j['method']),
    status: str(j['status']),
    amount: integer(j['amount']),
    createdAt: date(j['createdAt']),
    planName: strOrNull(asJson(j['plan'])['name']),
    adminNote: strOrNull(j['adminNote'] ?? j['reviewNote']),
  );
}
