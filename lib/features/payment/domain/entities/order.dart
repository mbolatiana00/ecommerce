import '../../../cart/domain/entities/cart_item.dart';
import 'delivery_info.dart';
import 'payment_method.dart';

class Order {
  final String id;
  final String reference;
  final double total;
  final String status;

  const Order({
    required this.id,
    required this.reference,
    required this.total,
    required this.status,
  });
}

class CreateOrderParams {
  final List<CartItem> items;
  final DeliveryInfo delivery;
  final PaymentMethod method;
  final double subtotal;
  final double deliveryFee;
  final double total;

  const CreateOrderParams({
    required this.items,
    required this.delivery,
    required this.method,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
  });
}
