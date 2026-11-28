import 'package:ecommerce/features/product/domain/entites/product.dart';

class CartEntity {
  final Product product;
  final int quantity;

  const CartEntity({required this.product, required this.quantity});

  double get subTotal => product.price * quantity;

  CartEntity copyWith({int? quantity}) =>
    CartEntity(product: product, quantity: quantity ?? this.quantity );
  }

