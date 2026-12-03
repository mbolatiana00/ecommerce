import 'package:ecommerce/main_widget.dart';
import 'package:ecommerce/core/storage/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app shows splash then opens login without a session',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWith((ref) => _EmptyTokenStorage()),
        ],
        child: const MainWidget(),
      ),
    );

    expect(find.text('Shop'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.text('Bon retour 👋'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}

class _EmptyTokenStorage extends TokenStorage {
  _EmptyTokenStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> readAccess() async => null;
}
