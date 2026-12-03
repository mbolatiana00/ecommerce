import '../repositories/product_repository.dart';

class GetCategories {
  final ProductRepository _repo;
  const GetCategories(this._repo);

  Future<List<String>> call() => _repo.getCategories();
}
