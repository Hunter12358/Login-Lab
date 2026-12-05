import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_lab/core/api/api_client.dart';

void main() {
  test('API client keeps the configured prefix and bearer header', () async {
    final tokenStore = TokenStore()..value = 'memory-token';
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:3000/api'),
      tokenStore: tokenStore,
      client: MockClient((request) async {
        expect(request.url.path, '/api/dashboard/summary');
        expect(request.headers['authorization'], 'Bearer memory-token');
        return http.Response('{}', 200);
      }),
    );
    await client.dashboard();
  });

  test('network failures produce a readable API message', () async {
    final client = ApiClient(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(
      client.dashboard(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Cannot reach the LoginLab API. Start the backend and try again.',
        ),
      ),
    );
  });

  test(
    'invalid JSON is reported as an API response error, not a network error',
    () async {
      final client = ApiClient(
        client: MockClient((_) async => http.Response('<html>', 200)),
      );
      await expectLater(
        client.dashboard(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'The API returned invalid JSON.',
          ),
        ),
      );
    },
  );

  test(
    'valid JSON with an unexpected top-level shape is rejected clearly',
    () async {
      final client = ApiClient(
        client: MockClient((_) async => http.Response('[]', 200)),
      );
      await expectLater(
        client.dashboard(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'The API returned an unexpected response body.',
          ),
        ),
      );
    },
  );
}
