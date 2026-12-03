import '../entities/payment_method.dart';
import '../entities/payment_transaction.dart';
import '../repositories/payment_repository.dart';

class InitiatePayment {
  final PaymentRepository _repo;
  const InitiatePayment(this._repo);

  Future<PaymentTransaction> call({
    required String orderId,
    required PaymentMethod method,
    required String phone,
  }) =>
      _repo.initiatePayment(orderId: orderId, method: method, phone: phone);
}
