import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/auth/session_controller.dart';

class MemoryStorage extends FlutterSecureStorage {
  String? data;
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => data;
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data = value;
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data = null;
  }
}

void main() {
  test(
    'opens sign in without a network request when no session exists',
    () async {
      final client = MockClient(
        (request) async => throw StateError('Unexpected request'),
      );
      final session = SessionController(
        ApiClient(
          client: client,
          storage: MemoryStorage(),
          baseUrl: 'https://example.test',
        ),
      );
      await session.initialize();
      expect(session.loading, isFalse);
      expect(session.profile, isNull);
      expect(session.startupError, isNull);
      session.dispose();
    },
  );

  test(
    'retains rotated CSRF and session cookies across client restarts',
    () async {
      final storage = MemoryStorage();
      var count = 0;
      final client = MockClient((request) async {
        count++;
        if (count == 1) {
          expect(request.url.path, '/api/v1/auth/csrf/');
          return http.Response(
            '{}',
            200,
            headers: {'set-cookie': 'csrftoken=first; Path=/; SameSite=Lax'},
          );
        }
        if (count == 2) {
          expect(request.headers['x-csrftoken'], 'first');
          expect(request.headers['referer'], 'https://example.test');
          return http.Response(
            '{}',
            200,
            headers: {
              'set-cookie':
                  'csrftoken=rotated; Path=/, sessionid=abc; HttpOnly; Path=/',
            },
          );
        }
        expect(request.headers['cookie'], contains('sessionid=abc'));
        expect(request.headers['x-csrftoken'], 'rotated');
        return http.Response(jsonEncode({'display_name': 'Alex'}), 200);
      });
      final first = ApiClient(
        client: client,
        storage: storage,
        baseUrl: 'https://example.test',
      );
      await first.request(
        'POST',
        'auth/login/',
        data: {'username': 'alex', 'password': 'secret'},
      );
      final second = ApiClient(
        client: client,
        storage: storage,
        baseUrl: 'https://example.test',
      );
      await second.restore();
      final result = await second.request(
        'PATCH',
        'profile/me/',
        data: {'bio': 'Hello'},
      );
      expect(result['display_name'], 'Alex');
    },
  );
  test('reads a JSON list without changing object responses', () async {
    final client = MockClient(
      (request) async => http.Response('[{"rating": 5}]', 200),
    );
    final api = ApiClient(
      client: client,
      storage: MemoryStorage(),
      baseUrl: 'https://example.test',
    );
    expect(await api.requestList('profiles/alex/reviews/'), [
      {'rating': 5},
    ]);
  });
  test('surfaces backend validation errors', () async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({
          'username': ['Already taken.'],
        }),
        400,
      ),
    );
    final api = ApiClient(
      client: client,
      storage: MemoryStorage(),
      baseUrl: 'https://example.test',
    );
    expect(
      () => api.request('GET', 'profile/me/'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'username: Already taken.',
        ),
      ),
    );
  });
}
