import 'package:ecommerce/features/product/domain/entites/product.dart';

import '../repositories/product_repository.dart';

class GetProductById {
  final ProductRepository _repo;
  const GetProductById(this._repo);

  Future<Product> call(String id) => _repo.getProductById(id);
}
