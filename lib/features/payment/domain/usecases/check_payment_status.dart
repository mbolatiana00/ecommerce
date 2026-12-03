import '../entities/payment_transaction.dart';
import '../repositories/payment_repository.dart';

class CheckPaymentStatus {
  final PaymentRepository _repo;
  const CheckPaymentStatus(this._repo);

  Future<PaymentTransaction> call(String transactionId) =>
      _repo.checkPaymentStatus(transactionId);
}
