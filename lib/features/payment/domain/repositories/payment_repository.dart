import '../entities/order.dart';
import '../entities/payment_method.dart';
import '../entities/payment_transaction.dart';

abstract class PaymentRepository {
  Future<Order> createOrder(CreateOrderParams params);

  Future<PaymentTransaction> initiatePayment({
    required String orderId,
    required PaymentMethod method,
    required String phone,
  });

  Future<PaymentTransaction> checkPaymentStatus(String transactionId);
}
