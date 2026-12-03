import 'payment_method.dart';
import 'payment_status.dart';

class PaymentTransaction {
  final String id;
  final String orderId;
  final PaymentMethod? method;
  final double amount;
  final PaymentStatus status;
  final String? reference;
  final String? message;

  const PaymentTransaction({
    required this.id,
    required this.orderId,
    this.method,
    required this.amount,
    required this.status,
    this.reference,
    this.message,
  });
}
