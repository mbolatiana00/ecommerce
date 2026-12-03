
class ApiEndpoints {
  static const baseUrl = String.fromEnvironment("API_URL", defaultValue: '');
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const google = '/auth/google';
  static const refresh = '/auth/refresh';
  static const me = '/auth/me';
  static const logout = '/auth/logout';

  // Produits
  static const products = '/products';
  static String product(String id) => '/products/$id';

  // Commandes
  static const orders = '/orders';

  static const category = '/categories';
}
List<dynamic> asList(dynamic d) {
  final u = unwrap(d);
  if (u is List) return u;
  if (u is Map) {
    for (final k in ['items', 'products', 'results', 'data']) {
      if (u[k] is List) return u[k] as List;
    }
  }
  return const [];
}
dynamic unwrap(dynamic d) =>
    (d is Map && d.containsKey('data')) ? d['data'] : d;