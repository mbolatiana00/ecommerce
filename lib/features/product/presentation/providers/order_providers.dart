import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const double KDeliveryFee = 5000;

final cartSubtotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold<double>(0, (sum, e) => sum + e.subTotal);
});

final deliveryFeeProvider = Provider<double>((ref) {
  return ref.watch(cartSubtotalProvider) == 0 ? 0 : KDeliveryFee;
});

final orderTotalProvider = Provider<double>((ref) {
  return ref.watch(cartSubtotalProvider) + ref.watch(deliveryFeeProvider);
});
