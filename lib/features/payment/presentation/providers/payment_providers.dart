import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../data/datasources/payment_remote_datasource.dart';
import '../../data/repositories/payment_repository_impl.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/repositories/payment_repository.dart';
import '../../domain/usecases/check_payment_status.dart';
import '../../domain/usecases/create_order.dart';
import '../../domain/usecases/initiate_payment.dart';

final paymentRemoteDataSourceProvider = Provider<PaymentRemoteDataSource>(
  (ref) => PaymentRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepositoryImpl(ref.watch(paymentRemoteDataSourceProvider)),
);

final createOrderProvider =
    Provider((ref) => CreateOrder(ref.watch(paymentRepositoryProvider)));
final initiatePaymentProvider =
    Provider((ref) => InitiatePayment(ref.watch(paymentRepositoryProvider)));
final checkPaymentStatusProvider =
    Provider((ref) => CheckPaymentStatus(ref.watch(paymentRepositoryProvider)));

/// Mode de paiement choisi dans l'écran de checkout.
final selectedPaymentMethodProvider =
    StateProvider<PaymentMethod?>((ref) => PaymentMethod.mvola);
