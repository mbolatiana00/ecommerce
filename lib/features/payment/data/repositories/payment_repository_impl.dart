import '../../domain/entities/order.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/payment_remote_datasource.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final PaymentRemoteDataSource _remote;
  PaymentRepositoryImpl(this._remote);

  @override
  Future<Order> createOrder(CreateOrderParams params) =>
      _remote.createOrder(params);

  @override
  Future<PaymentTransaction> initiatePayment({
    required String orderId,
    required PaymentMethod method,
    required String phone,
  }) =>
      _remote.initiatePayment(orderId: orderId, method: method, phone: phone);

  @override
  Future<PaymentTransaction> checkPaymentStatus(String transactionId) =>
      _remote.checkPaymentStatus(transactionId);
}
