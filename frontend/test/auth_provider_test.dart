import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_lab/core/api/api_client.dart';
import 'package:login_lab/core/state/providers.dart';

void main() {
  test('successful login stores bearer token in memory and profile', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/auth/login');
      expect(jsonDecode(request.body)['password'], 'pass');
      return http.Response(
        jsonEncode({
          'accessToken': 'jwt-test',
          'user': {
            'id': 'u1',
            'username': 'lab.admin',
            'displayName': 'Lab Admin',
          },
        }),
        201,
      );
    });
    final tokenStore = TokenStore();
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWith((ref) => tokenStore),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            client: client,
            tokenStore: ref.watch(tokenStoreProvider),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final ok = await container
        .read(authProvider.notifier)
        .login('lab.admin', 'pass');
    expect(ok, isTrue);
    expect(container.read(authProvider).user?.username, 'lab.admin');
    expect(tokenStore.value, 'jwt-test');
    container.read(authProvider.notifier).logout();
    expect(tokenStore.value, isNull);
  });

  test(
    'bad credentials return a generic UI error and store no token',
    () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'statusCode': 401,
            'message': 'Invalid credentials',
            'error': 'Unauthorized',
          }),
          401,
        ),
      );
      final tokenStore = TokenStore();
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWith((ref) => tokenStore),
          apiClientProvider.overrideWith(
            (ref) => ApiClient(
              client: client,
              tokenStore: ref.watch(tokenStoreProvider),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final ok = await container
          .read(authProvider.notifier)
          .login('unknown', 'secret');
      expect(ok, isFalse);
      expect(
        container.read(authProvider).error,
        'Username or password is incorrect.',
      );
      expect(tokenStore.value, isNull);
    },
  );

  test(
    'an expired API token is cleared and the auth state is logged out',
    () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'accessToken': 'expired-token',
              'user': {
                'id': 'u1',
                'username': 'lab.admin',
                'displayName': 'Lab Admin',
              },
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode({
            'statusCode': 401,
            'message': 'A valid bearer token is required.',
          }),
          401,
        );
      });
      final tokenStore = TokenStore();
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWith((ref) => tokenStore),
          httpClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(authProvider.notifier).login('lab.admin', 'pass'),
        isTrue,
      );
      expect(tokenStore.value, 'expired-token');
      await expectLater(
        container.read(apiClientProvider).dashboard(),
        throwsA(isA<ApiException>()),
      );
      expect(tokenStore.value, isNull);
      expect(container.read(authProvider).authenticated, isFalse);
    },
  );
}
