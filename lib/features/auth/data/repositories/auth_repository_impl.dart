import 'package:ecommerce/core/error/failure.dart';
import 'package:ecommerce/core/error/result.dart';
import 'package:ecommerce/core/storage/token_storage.dart';
import 'package:ecommerce/features/auth/data/datasource/auth_remote_datasource.dart';
import 'package:ecommerce/features/auth/domain/entities/user.dart';
import 'package:ecommerce/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final TokenStorage _storage;
  static bool _googleInitialized = false;
  AuthRepositoryImpl(this._remote, this._storage);

  @override
  Future<Result<User>> getCurrentUser() => guard(() => _remote.me());

  @override
  Future<bool> hasSession() async => (await _storage.readAccess()) != null;
  @override
  Future<Result<User>> login({
    required String email,
    required String password,
  }) => guard(() async {
    final r = await _remote.login(email, password);
    final token = r.accessToken;
    if (token == null) {
      throw const ServerFailure('Réponse de connexion invalide : token manquant');
    }
    await _storage.save(access: token, refresh: r.refreshToken);
    return r.user;
  });

  @override
  Future<Result<User>> loginWithGoogle() => guard(() async {
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(
        clientId: const String.fromEnvironment(
          'GOOGLE_CLIENT_ID',
          defaultValue: '',
        ).isEmpty
            ? null
            : const String.fromEnvironment('GOOGLE_CLIENT_ID'),
      );
      _googleInitialized = true;
    }

    late final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const UnknownFailure('Connexion Google annulée');
      }
      throw ServerFailure(
        e.description?.isNotEmpty == true
            ? e.description!
            : 'Impossible de configurer Google Sign-In',
        null,
      );
    }
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const ServerFailure(
        'Google n’a pas fourni de jeton d’identification',
      );
    }

    final r = await _remote.loginWithGoogle(
      idToken: idToken,
      email: account.email,
      name: account.displayName,
    );
    final token = r.accessToken;
    if (token == null) {
      throw const ServerFailure(
        'Réponse de connexion Google invalide : token manquant',
      );
    }
    await _storage.save(access: token, refresh: r.refreshToken);
    return r.user;
  });

  @override
  Future<void> logout() async {
    try {
      await _remote.logout();
    } catch (_) {}
    await _storage.clear();
  }

  @override
  Future<Result<User>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) => guard(() async {
    final r = await _remote.register(
      name: name,
      email: email,
      password: password,
      phone: phone,
    );
    final token = r.accessToken;
    if (token != null) {
      await _storage.save(access: token, refresh: r.refreshToken);
    }
    return r.user;
  });
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(tokenStorageProvider),
  ),
);
