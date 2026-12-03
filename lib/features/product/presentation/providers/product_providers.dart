import 'package:ecommerce/core/error/failure.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/product/data/datasource/product_remote_datasource.dart';
import 'package:ecommerce/features/product/data/repositories/product_repository_impl.dart';
import 'package:ecommerce/features/product/domain/entites/product.dart';
import 'package:ecommerce/features/product/domain/repositories/product_repository.dart';
import 'package:ecommerce/features/product/domain/usecases/get_categories.dart';
import 'package:ecommerce/features/product/domain/usecases/get_product_by_id.dart';
import 'package:ecommerce/features/product/domain/usecases/get_products.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


// ---------- Injection ----------
final productRemoteDataSourceProvider = Provider<ProductRemoteDataSource>(
  (ref) => ProductRemoteDataSource(ref.watch(dioProvider)),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(ref.watch(productRemoteDataSourceProvider)),
);

final getProductsProvider =
    Provider((ref) => GetProducts(ref.watch(productRepositoryProvider)));
final getProductByIdProvider =
    Provider((ref) => GetProductById(ref.watch(productRepositoryProvider)));
final getCategoriesProvider =
    Provider((ref) => GetCategories(ref.watch(productRepositoryProvider)));

// ---------- État de la liste (pagination + filtres) ----------
class ProductListState {
  final List<Product> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int page;
  final String? error;
  final String? category; // null = Tous
  final String query;

  const ProductListState({
    this.items = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.page = 1,
    this.error,
    this.category,
    this.query = '',
  });

  ProductListState copyWith({
    List<Product>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? page,
    String? error,
    bool clearError = false,
    String? category,
    bool resetCategory = false,
    String? query,
  }) =>
      ProductListState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasMore: hasMore ?? this.hasMore,
        page: page ?? this.page,
        error: clearError ? null : (error ?? this.error),
        category: resetCategory ? null : (category ?? this.category),
        query: query ?? this.query,
      );
}

class ProductListNotifier extends Notifier<ProductListState> {
  static const _limit = 20;
  int _token = 0; // ignore les réponses obsolètes

  @override
  ProductListState build() {
    Future.microtask(refresh);
    return const ProductListState(isLoading: true);
  }

  Future<void> refresh() async {
    final token = ++_token;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
      page: 1,
      hasMore: true,
    );
    try {
      final items = await ref.read(getProductsProvider)(
        page: 1,
        limit: _limit,
        category: state.category,
        query: state.query,
      );
      if (token != _token) return;
      state = state.copyWith(
        items: items,
        isLoading: false,
        page: 1,
        hasMore: items.length >= _limit,
      );
    } catch (e) {
      if (token != _token) return;
      state = state.copyWith(
        isLoading: false,
        error: e is Failure ? e.message : e.toString(),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final token = _token;
    final next = state.page + 1;
    state = state.copyWith(isLoadingMore: true);
    try {
      final items = await ref.read(getProductsProvider)(
        page: next,
        limit: _limit,
        category: state.category,
        query: state.query,
      );
      if (token != _token) return;
      state = state.copyWith(
        items: [...state.items, ...items],
        isLoadingMore: false,
        page: next,
        hasMore: items.length >= _limit,
      );
    } catch (error) {
      if (token != _token) return;
      state = state.copyWith(
        isLoadingMore: false,
        error: error is Failure ? error.message : error.toString(),
      );
    }
  }

  void setCategory(String? category) {
    if (state.category == category) return;
    state = state.copyWith(
      category: category,
      resetCategory: category == null,
      items: const [],
    );
    refresh();
  }

  void setQuery(String query) {
    if (state.query == query) return;
    state = state.copyWith(query: query, items: const []);
    refresh();
  }
}

final productListProvider =
    NotifierProvider<ProductListNotifier, ProductListState>(
        ProductListNotifier.new);

final categoriesProvider = FutureProvider<List<String>>(
  (ref) => ref.read(getCategoriesProvider)(),
);

final productDetailProvider =
    FutureProvider.autoDispose.family<Product, String>(
  (ref, id) => ref.read(getProductByIdProvider)(id),
);
