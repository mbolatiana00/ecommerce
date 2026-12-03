import '../../../../core/network/api_helper.dart';
import '../../domain/entities/order.dart';

class OrderModel extends Order {
  const OrderModel({
    required super.id,
    required super.reference,
    required super.total,
    required super.status,
  });

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id'].toString(),
        reference: (j['reference'] ?? j['number'] ?? j['id']).toString(),
        total: toDoubleOrNull(j['total']) ?? 0,
        status: (j['status'] ?? 'pending').toString(),
      );
}
