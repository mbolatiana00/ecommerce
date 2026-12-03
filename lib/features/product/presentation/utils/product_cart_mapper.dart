import '../../../cart/domain/entities/cart_item.dart';
import '../../domain/entites/product.dart';

extension ProductToCartItem on Product {
  CartItem toCartItem({int quantity = 1}) => CartItem(
        productId: id,
        name: name,
        price: price,
        imageUrl: imageUrl,
        quantity: quantity,
      );
}
