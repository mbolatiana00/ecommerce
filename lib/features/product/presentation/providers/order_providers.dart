import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const double KFreeDeliveryFee = 100000;

const double KDeliveryFee = 5000;

final cartSubtotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold<double>(0, (sum, e) => sum + e.subTotal);
});

final deliveryFeeProvider = Provider<double>((ref) {
  final sub = ref.watch(cartSubtotalProvider);

  if (sub == 0 || sub >= KFreeDeliveryFee) return 0;

  return KDeliveryFee;
});

final orderTotalProvider = Provider<double>((ref) {
  return ref.watch(cartSubtotalProvider) + ref.watch(deliveryFeeProvider);
});
