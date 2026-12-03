import 'package:ecommerce/features/product/domain/entites/product.dart';

class CartEntity {
  final Product product;
  final int quantity;

  const CartEntity({required this.product, required this.quantity});
  
  String get id => product.id;

  double get subTotal => product.price * quantity;

  CartEntity copyWith({int? quantity}) =>
    CartEntity(product: product, quantity: quantity ?? this.quantity );
  }

