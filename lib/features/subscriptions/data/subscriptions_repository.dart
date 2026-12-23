import '../../../core/network/api_client.dart';
import '../../../shared/models/json.dart';
import '../domain/models.dart';

class SubscriptionsRepository {
  SubscriptionsRepository(this._api);
  final ApiClient _api;

  Future<List<Plan>> plans() async => asJsonList(await _api.get<Object?>('/subscriptions/plans')).map(Plan.fromJson).toList();
  Future<MySubscription> me() async => MySubscription.fromJson(await _api.get<Object?>('/subscriptions/me'));
  Future<Paged<SubscriptionHistoryItem>> history({int page = 1}) async =>
      Paged.fromJson(await _api.get<Object?>('/subscriptions/history', query: {'page': page, 'pageSize': 20}), SubscriptionHistoryItem.fromJson);
  Future<PaymentMethods> methods() async => PaymentMethods.fromJson(await _api.get<Object?>('/payments/methods'));

  /// Starts a Zarinpal payment; returns the gateway StartPay URL to open in the system browser.
  Future<({String paymentId, Uri payUrl})> purchase(String planId) async {
    final j = asJson(await _api.post<Object?>('/subscriptions/purchase', body: {'planId': planId}));
    final url = Uri.parse(str(j['payUrl']));
    if (url.scheme != 'https' || !url.host.endsWith('zarinpal.com')) throw const FormatException('unexpected gateway url');
    return (paymentId: str(j['paymentId']), payUrl: url);
  }

  Future<String> submitCardToCard({
    required String planId,
    required String trackingCode,
    required String payerCardLast4,
    required DateTime paidAt,
    String? receiptBase64,
  }) async {
    final j = asJson(
      await _api.post<Object?>(
        '/payments/card-to-card',
        body: {
          'planId': planId,
          'trackingCode': trackingCode,
          'payerCardLast4': payerCardLast4,
          'paidAt': paidAt.toUtc().toIso8601String(),
          if (receiptBase64 != null) 'receiptBase64': receiptBase64,
        },
      ),
    );
    return str(j['paymentId']);
  }

  Future<Paged<PaymentRecord>> myPayments({int page = 1}) async =>
      Paged.fromJson(await _api.get<Object?>('/payments/me', query: {'page': page, 'pageSize': 20}), PaymentRecord.fromJson);
}
