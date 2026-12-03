import 'package:dio/dio.dart';

import '../../../../core/network/api_helper.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/payment_method.dart';
import '../models/order_model.dart';
import '../models/payment_transaction_model.dart';

abstract class PaymentRemoteDataSource {
  Future<OrderModel> createOrder(CreateOrderParams params);
  Future<PaymentTransactionModel> initiatePayment({
    required String orderId,
    required PaymentMethod method,
    required String phone,
  });
  Future<PaymentTransactionModel> checkPaymentStatus(String transactionId);
}

class PaymentRemoteDataSourceImpl implements PaymentRemoteDataSource {
  final Dio _dio;
  PaymentRemoteDataSourceImpl(this._dio);

  @override
  Future<OrderModel> createOrder(CreateOrderParams p) => guardDio(() async {
        final res = await _dio.post('/orders', data: {
          'items': [
            for (final i in p.items)
              {
                'productId': i.productId,
                'name': i.name,
                'price': i.price,
                'quantity': i.quantity,
              },
          ],
          'delivery': {
            'fullName': p.delivery.fullName,
            'phone': p.delivery.phone,
            'address': p.delivery.address,
            'zone': p.delivery.zone,
            'note': p.delivery.note,
          },
          'subtotal': p.subtotal,
          'deliveryFee': p.deliveryFee,
          'total': p.total,
          'paymentMethod': p.method.code,
        });
        return OrderModel.fromJson(unwrap(res.data) as Map<String, dynamic>);
      });

  @override
  Future<PaymentTransactionModel> initiatePayment({
    required String orderId,
    required PaymentMethod method,
    required String phone,
  }) =>
      guardDio(() async {
        final res = await _dio.post('/payments', data: {
          'orderId': orderId,
          'method': method.code,
          'phone': phone,
        });
        return PaymentTransactionModel.fromJson(
            unwrap(res.data) as Map<String, dynamic>);
      });

  @override
  Future<PaymentTransactionModel> checkPaymentStatus(String transactionId) =>
      guardDio(() async {
        final res = await _dio.get('/payments/$transactionId');
        return PaymentTransactionModel.fromJson(
            unwrap(res.data) as Map<String, dynamic>);
      });
}
