import 'package:ecommerce/features/cart/domain/entities/cart_entity.dart';
import 'package:ecommerce/features/product/domain/entites/product.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartNotifier extends Notifier<List<CartEntity>> {
  @override
  List<CartEntity> build() => const [];

  void add(Product product, [int qty = 1]) {
    final index = state.indexWhere((e) => e.id == product.id);
    if (index == -1) {
      state = [...state, CartEntity(product: product, quantity: qty)];
      return;
    }
    state = [
      for (var i = 0; i < state.length; i++)
        if (i == index)
          state[i].copyWith(quantity: state[i].quantity + qty)
        else
          state[i],
    ];
  }

  void increment(String id) {
    state = [
      for (final e in state)
        if (e.id == id) e.copyWith(quantity: e.quantity + 1) else e,
    ];
  }

  void decrement(String id) {
    state = [
      for (final e in state)
        if (e.id == id) e.copyWith(quantity: e.quantity - 1) else e,
    ].where((e) => e.quantity > 0).toList();
  }

  void remove(String id) {
    state = state.where((e) => e.id != id).toList();
  }

  void clear() => state = const [];
}

final cartProvider =
    NotifierProvider<CartNotifier, List<CartEntity>>(CartNotifier.new);

/// Nombre total d'articles (badge du panier).
final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).fold(0, (sum, e) => sum + e.quantity),
);