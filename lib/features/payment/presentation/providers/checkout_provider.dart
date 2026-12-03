import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../product/presentation/providers/order_providers.dart';
import '../../domain/entities/delivery_info.dart';
import '../../../cart/domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/payment_status.dart';
import '../../domain/entities/payment_transaction.dart';
import 'payment_providers.dart';

enum CheckoutStatus {
  idle,
  creatingOrder,
  initiatingPayment,
  awaitingPayment,
  success,
  failed,
}

String errorMessage(Object error) {
  if (error is Failure) return error.message;
  return error.toString();
}

class CheckoutState {
  final CheckoutStatus status;
  final Order? order;
  final PaymentTransaction? transaction;
  final PaymentMethod? method;
  final String? error;
  final String? orderRequestKey;

  const CheckoutState({
    this.status = CheckoutStatus.idle,
    this.order,
    this.transaction,
    this.method,
    this.error,
    this.orderRequestKey,
  });

  bool get isBusy =>
      status == CheckoutStatus.creatingOrder ||
      status == CheckoutStatus.initiatingPayment ||
      status == CheckoutStatus.awaitingPayment;

  CheckoutState copyWith({
    CheckoutStatus? status,
    Order? order,
    PaymentTransaction? transaction,
    PaymentMethod? method,
    String? error,
    String? orderRequestKey,
    bool clearError = false,
  }) =>
      CheckoutState(
        status: status ?? this.status,
        order: order ?? this.order,
        transaction: transaction ?? this.transaction,
        method: method ?? this.method,
        error: clearError ? null : (error ?? this.error),
        orderRequestKey: orderRequestKey ?? this.orderRequestKey,
      );
}

class CheckoutNotifier extends Notifier<CheckoutState> {
  static const _interval = Duration(seconds: 4);
  static const _maxAttempts = 45; // ≈ 3 minutes

  Timer? _timer;
  int _attempts = 0;
  bool _checking = false;

  @override
  CheckoutState build() {
    ref.onDispose(_stopPolling);
    return const CheckoutState();
  }

  Future<void> submit({
    required DeliveryInfo delivery,
    required PaymentMethod method,
    String? phone,
  }) async {
    if (state.isBusy) return;

    final cartItems = ref.read(cartProvider);
    final items = [
      for (final cartItem in cartItems)
        CartItem(
          productId: cartItem.product.id,
          name: cartItem.product.name,
          price: cartItem.product.price,
          imageUrl: cartItem.product.imageUrl,
          quantity: cartItem.quantity,
        ),
    ];
    if (items.isEmpty) {
      state = CheckoutState(
        status: CheckoutStatus.failed,
        method: method,
        error: 'Votre panier est vide',
      );
      return;
    }

    final subtotal = ref.read(cartSubtotalProvider);
    final fee = ref.read(deliveryFeeProvider);
    final total = ref.read(orderTotalProvider);

    final requestKey = jsonEncode({
      'items': [
        for (final item in items)
          [item.productId, item.name, item.price, item.quantity],
      ],
      'delivery': [
        delivery.fullName,
        delivery.phone,
        delivery.address,
        delivery.zone,
        delivery.note,
      ],
      'method': method.code,
      'subtotal': subtotal,
      'deliveryFee': fee,
      'total': total,
    });
    final previousState = state;
    final existing = previousState.orderRequestKey == requestKey
        ? previousState.order
        : null;

    state = CheckoutState(
      status: existing == null
          ? CheckoutStatus.creatingOrder
          : CheckoutStatus.initiatingPayment,
      order: existing,
      method: method,
      orderRequestKey: existing == null ? null : requestKey,
    );

    try {
      final order = existing ??
          await ref.read(createOrderProvider)(
            CreateOrderParams(
              items: items,
              delivery: delivery,
              method: method,
              subtotal: subtotal,
              deliveryFee: fee,
              total: total,
            ),
          );
      state = state.copyWith(order: order, orderRequestKey: requestKey);

      if (!method.isMobileMoney) {
        _completeSuccess();
        return;
      }

      state = state.copyWith(status: CheckoutStatus.initiatingPayment);
      final tx = await ref.read(initiatePaymentProvider)(
        orderId: order.id,
        method: method,
        phone: phone ?? delivery.phone,
      );
      state = state.copyWith(
        transaction: tx,
        status: CheckoutStatus.awaitingPayment,
      );
      _handleTransaction(tx);
    } catch (e) {
      state = state.copyWith(
        status: CheckoutStatus.failed,
        error: errorMessage(e),
      );
    }
  }

  void _handleTransaction(PaymentTransaction tx) {
    switch (tx.status) {
      case PaymentStatus.success:
        _completeSuccess();
        break;
      case PaymentStatus.failed:
      case PaymentStatus.cancelled:
        _stopPolling();
        state = state.copyWith(
          status: CheckoutStatus.failed,
          error: tx.message ?? 'Paiement refusé ou annulé',
        );
        break;
      case PaymentStatus.pending:
        if (_timer == null) _startPolling(tx.id);
        break;
    }
  }

  void _startPolling(String transactionId) {
    _stopPolling();
    _attempts = 0;
    _timer = Timer.periodic(_interval, (_) async {
      if (_checking) return;
      _attempts++;
      if (_attempts > _maxAttempts) {
        _stopPolling();
        state = state.copyWith(
          status: CheckoutStatus.failed,
          error: 'Délai dépassé. Vérifiez votre téléphone puis réessayez.',
        );
        return;
      }
      _checking = true;
      try {
        final tx = await ref.read(checkPaymentStatusProvider)(transactionId);
        if (state.status != CheckoutStatus.awaitingPayment) return;
        state = state.copyWith(transaction: tx);
        if (tx.status != PaymentStatus.pending) {
          _stopPolling();
          _handleTransaction(tx);
        }
      } on NetworkFailure {
        // Une erreur réseau passagère est retentée au prochain tick.
      } on TimeoutFailure {
        // Une erreur réseau passagère est retentée au prochain tick.
      } on Failure catch (error) {
        if (state.status != CheckoutStatus.awaitingPayment) return;
        _stopPolling();
        state = state.copyWith(
          status: CheckoutStatus.failed,
          error: error.message,
        );
      } catch (error) {
        if (state.status != CheckoutStatus.awaitingPayment) return;
        _stopPolling();
        state = state.copyWith(
          status: CheckoutStatus.failed,
          error: errorMessage(error),
        );
      } finally {
        _checking = false;
      }
    });
  }

  void _stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  void _completeSuccess() {
    _stopPolling();
    ref.read(cartProvider.notifier).clear();
    state = state.copyWith(status: CheckoutStatus.success, clearError: true);
  }

  /// L'utilisateur arrête d'attendre la confirmation.
  void cancelWaiting() {
    _stopPolling();
    state = state.copyWith(
      status: CheckoutStatus.failed,
      error: 'Paiement annulé',
    );
  }

  void reset() {
    _stopPolling();
    state = const CheckoutState();
  }
}

final checkoutProvider =
    NotifierProvider<CheckoutNotifier, CheckoutState>(CheckoutNotifier.new);
