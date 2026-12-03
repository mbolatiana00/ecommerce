

import 'package:ecommerce/features/product/domain/entites/product.dart';
import 'package:ecommerce/features/product/domain/repositories/product_repository.dart';

class GetProducts {
  final ProductRepository _repo;
  const GetProducts(this._repo);

  Future<List<Product>> call({
    int page = 1,
    int limit = 20,
    String? category,
    String? query,
  }) =>
      _repo.getProducts(
        page: page,
        limit: limit,
        category: category,
        search: query,
      );
}
