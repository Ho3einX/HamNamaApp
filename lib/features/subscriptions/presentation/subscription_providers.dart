import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/providers.dart';
import '../../authentication/presentation/session_controller.dart';
import '../domain/models.dart';

final mySubscriptionProvider = FutureProvider<MySubscription>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(subscriptionsRepositoryProvider).me();
});
final plansProvider = FutureProvider.autoDispose<List<Plan>>((ref) => ref.watch(subscriptionsRepositoryProvider).plans());
final paymentMethodsProvider = FutureProvider.autoDispose<PaymentMethods>((ref) => ref.watch(subscriptionsRepositoryProvider).methods());
