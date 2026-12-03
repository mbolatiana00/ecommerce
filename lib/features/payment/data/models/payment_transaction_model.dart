import '../../../../core/network/api_helper.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/payment_status.dart';
import '../../domain/entities/payment_transaction.dart';

class PaymentTransactionModel extends PaymentTransaction {
  const PaymentTransactionModel({
    required super.id,
    required super.orderId,
    super.method,
    required super.amount,
    required super.status,
    super.reference,
    super.message,
  });

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> j) =>
      PaymentTransactionModel(
        id: (j['id'] ?? j['transactionId'] ?? j['transaction_id']).toString(),
        orderId: (j['orderId'] ?? j['order_id'] ?? '').toString(),
        method: PaymentMethod.fromCode(j['method']?.toString()),
        amount: toDoubleOrNull(j['amount']) ?? 0,
        status: PaymentStatus.fromString(j['status']?.toString()),
        reference: j['reference']?.toString(),
        message: j['message']?.toString(),
      );
}
