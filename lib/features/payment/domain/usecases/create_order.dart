import '../entities/order.dart';
import '../repositories/payment_repository.dart';

class CreateOrder {
  final PaymentRepository _repo;
  const CreateOrder(this._repo);

  Future<Order> call(CreateOrderParams params) => _repo.createOrder(params);
}
