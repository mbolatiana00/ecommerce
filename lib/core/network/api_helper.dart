import 'package:dio/dio.dart';

import '../error/failure.dart';
import '../error/result.dart';

dynamic unwrap(dynamic data) =>
    data is Map && data.containsKey('data') ? data['data'] : data;

double? toDoubleOrNull(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

Future<T> guardDio<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on Failure catch (_) {
    rethrow;
  } on DioException catch (error) {
    throw mapDioException(error);
  } catch (error) {
    throw UnknownFailure(error.toString());
  }
}
