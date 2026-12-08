import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:knowledge_keeper_client/core/api/auth_interceptor.dart';
import 'package:knowledge_keeper_client/core/storage/token_storage.dart';

/// Faux serveur HTTP : chaque requête est passée à [handler], qui renvoie (statut, corps JSON).
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final (int, Object) Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = handler(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TokenStorage storage;
  late bool sessionExpired;

  AuthTokens tokens({required String access, Duration accessTtl = const Duration(minutes: 15)}) =>
      AuthTokens(
        accessToken: access,
        refreshToken: 'refresh-$access',
        accessExpiresAt: DateTime.now().add(accessTtl),
        refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
      );

  Map<String, Object> tokenJson(String access) => {
        'access_token': access,
        'refresh_token': 'refresh-$access',
        'token_type': 'Bearer',
        'expires_in': 900,
        'refresh_expires_in': 604800,
      };

  /// Construit un client authentifié dont toutes les requêtes passent par [adapter].
  Dio buildClient(FakeAdapter adapter) {
    final refreshClient = Dio()..httpClientAdapter = adapter;
    return Dio()
      ..httpClientAdapter = adapter
      ..interceptors.add(
        AuthInterceptor(
          storage: storage,
          refreshClient: refreshClient,
          onSessionExpired: () => sessionExpired = true,
        ),
      );
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = TokenStorage(const FlutterSecureStorage());
    sessionExpired = false;
  });

  test('adds the bearer token to requests', () async {
    await storage.save(tokens(access: 'a1'));
    final adapter = FakeAdapter((_) => (200, {'id': 1, 'email': 'a@b.c'}));

    await buildClient(adapter).get<dynamic>('/auth/me');

    expect(adapter.requests.single.headers['Authorization'], 'Bearer a1');
  });

  test('refreshes the token on 401 and replays the request', () async {
    await storage.save(tokens(access: 'old'));
    final adapter = FakeAdapter((options) {
      if (options.path == '/auth/refresh') return (200, tokenJson('new'));
      final auth = options.headers['Authorization'];
      return auth == 'Bearer new' ? (200, {'ok': true}) : (401, {'error': 'invalid_access_token'});
    });

    final response = await buildClient(adapter).get<dynamic>('/auth/me');

    expect(response.data, {'ok': true});
    expect(adapter.requests.map((r) => r.path), ['/auth/me', '/auth/refresh', '/auth/me']);
    expect((await storage.read())?.accessToken, 'new');
    expect(sessionExpired, isFalse);
  });

  test('refreshes before the request when the access token is about to expire', () async {
    await storage.save(tokens(access: 'old', accessTtl: const Duration(seconds: 5)));
    final adapter = FakeAdapter((options) {
      if (options.path == '/auth/refresh') return (200, tokenJson('new'));
      return (200, {'ok': true});
    });

    await buildClient(adapter).get<dynamic>('/auth/me');

    expect(adapter.requests.map((r) => r.path), ['/auth/refresh', '/auth/me']);
    expect(adapter.requests.last.headers['Authorization'], 'Bearer new');
  });

  test('expires the session when the refresh token is rejected', () async {
    await storage.save(tokens(access: 'old'));
    final adapter = FakeAdapter((options) {
      if (options.path == '/auth/refresh') return (401, {'error': 'invalid_refresh_token'});
      return (401, {'error': 'invalid_access_token'});
    });

    await expectLater(
      buildClient(adapter).get<dynamic>('/auth/me'),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 401)),
    );
    expect(sessionExpired, isTrue);
    expect(await storage.read(), isNull);
  });

  test('only refreshes once when several requests fail at the same time', () async {
    await storage.save(tokens(access: 'old'));
    var refreshCount = 0;
    final adapter = FakeAdapter((options) {
      if (options.path == '/auth/refresh') {
        refreshCount++;
        return (200, tokenJson('new'));
      }
      final auth = options.headers['Authorization'];
      return auth == 'Bearer new' ? (200, {'ok': true}) : (401, {'error': 'invalid_access_token'});
    });
    final client = buildClient(adapter);

    await Future.wait([client.get<dynamic>('/a'), client.get<dynamic>('/b'), client.get<dynamic>('/c')]);

    expect(refreshCount, 1);
  });
}
