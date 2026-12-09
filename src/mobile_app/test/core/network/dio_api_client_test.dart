import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/core/config/env.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/dio_api_client.dart';
import 'package:exma_mobile/core/session/session_state.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

class _MockAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;
  final List<RequestOptions> requests = [];

  _MockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await requestStream?.drain<void>();
    return handler(options, requestStream);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late InMemoryTokenStore tokenStore;

  setUp(() async {
    tokenStore = InMemoryTokenStore();
    await tokenStore.writeAccessToken('jwt_test_token');
  });

  DioApiClient buildClient(
    _MockAdapter adapter, {
    Future<void> Function()? onUnauthorized,
  }) {
    final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8000/api/v1'))
      ..httpClientAdapter = adapter;
    return DioApiClient(
      dio: dio,
      tokenStore: tokenStore,
      onUnauthorized: onUnauthorized,
    );
  }

  test('GET attaches JWT and parses data + meta envelope', () async {
    final adapter = _MockAdapter((options, _) async {
      expect(options.headers['Authorization'], 'Bearer jwt_test_token');
      expect(options.headers['X-Client-Platform'], 'android-flutter');
      return _jsonBody({
        'data': {'id': 'bill_1'},
        'meta': {
          'request_id': 'req_1',
          'server_time': '2026-11-25T10:00:00Z',
        },
      });
    });

    final client = buildClient(adapter);
    final res = await client.get('/bills/bill_1');
    expect(res.data['id'], 'bill_1');
    expect(res.requestId, 'req_1');
  });

  test('POST and DELETE attach Idempotency-Key', () async {
    final adapter = _MockAdapter((options, _) async {
      return _jsonBody({
        'data': {'ok': true},
        'meta': {
          'request_id': 'req_2',
          'server_time': '2026-11-25T10:00:00Z',
        },
      });
    });

    final client = buildClient(adapter);
    await client.post('/bills', body: {'title': 'Test'}, idempotencyKey: 'k1');
    await client.delete('/payment-profile/qr', idempotencyKey: 'k2');

    expect(adapter.requests[0].headers['Idempotency-Key'], 'k1');
    expect(adapter.requests[1].headers['Idempotency-Key'], 'k2');
  });

  test('timeout on mutating request throws NetworkUncertainException without retry',
      () async {
    final adapter = _MockAdapter((options, _) async {
      throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 15),
        requestOptions: options,
      );
    });

    final client = buildClient(adapter);
    await expectLater(
      () => client.post('/bills/1/confirm', idempotencyKey: 'fixed-key-123'),
      throwsA(
        isA<NetworkUncertainException>()
            .having((e) => e.idempotencyKey, 'idempotencyKey', 'fixed-key-123')
            .having((e) => e.endpoint, 'endpoint', '/bills/1/confirm'),
      ),
    );
    expect(adapter.requests.length, 1);
  });

  test('401 invokes onUnauthorized and throws parsed ApiError', () async {
    var unauthorizedCalled = false;
    final adapter = _MockAdapter((_, __) async {
      return _jsonBody(
        {
          'error': {
            'code': 'TOKEN_EXPIRED',
            'message': 'Phiên đăng nhập đã hết hạn.',
            'request_id': 'req_401',
          },
        },
        statusCode: 401,
      );
    });

    final client = buildClient(
      adapter,
      onUnauthorized: () async {
        unauthorizedCalled = true;
      },
    );

    await expectLater(
      () => client.get('/users/me'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.code, 'code', 'TOKEN_EXPIRED'),
      ),
    );
    expect(unauthorizedCalled, isTrue);
  });

  test('postMultipart uploads file and getBytes returns binary payload',
      () async {
    final tempFile = File('${Directory.systemTemp.path}/exma_qr_test.png')
      ..writeAsBytesSync([1, 2, 3, 4]);
    addTearDown(() => tempFile.deleteSync());

    final adapter = _MockAdapter((options, _) async {
      if (options.method == 'POST') {
        return _jsonBody({
          'data': {'uploaded': true},
          'meta': {
            'request_id': 'req_up',
            'server_time': '2026-11-25T10:00:00Z',
          },
        });
      }
      return ResponseBody.fromBytes([9, 8, 7], 200);
    });

    final client = buildClient(adapter);
    final upRes = await client.postMultipart(
      '/payment-profile/qr',
      fileField: 'file',
      filePath: tempFile.path,
      idempotencyKey: 'qr-key',
    );
    expect(upRes.data['uploaded'], isTrue);

    final bytes = await client.getBytes('/transfers/t1/qr');
    expect(bytes, [9, 8, 7]);
  });

  test('getBytes decodes JSON error envelope and parses list field_errors',
      () async {
    final adapter = _MockAdapter((_, __) async {
      return ResponseBody.fromBytes(
        utf8.encode(jsonEncode({
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'Dữ liệu không hợp lệ.',
            'field_errors': [
              {'field': 'email', 'message': 'Email sai định dạng'},
            ],
            'request_id': 'req_422',
          },
        })),
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final client = buildClient(adapter);
    await expectLater(
      () => client.getBytes('/transfers/t1/qr'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.code, 'code', 'VALIDATION_ERROR')
            .having(
              (e) => e.fieldErrors['email'],
              'fieldErrors[email]',
              'Email sai định dạng',
            ),
      ),
    );
  });

  test('malformed 200 envelope throws ApiError(INVALID_RESPONSE)', () async {
    final adapter = _MockAdapter((_, __) async {
      return _jsonBody({'unexpected': true});
    });

    final client = buildClient(adapter);
    await expectLater(
      () => client.get('/bills'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.code, 'code', 'INVALID_RESPONSE'),
      ),
    );
  });

  test(
      '401 on /auth/login, /auth/verify-otp, includeAuth=false, or empty token never calls onUnauthorized',
      () async {
    var unauthorizedCalls = 0;
    final adapter = _MockAdapter((options, _) async {
      return _jsonBody(
        {
          'error': {
            'code': 'INVALID_CREDENTIALS',
            'message': 'Sai mật khẩu.',
            'request_id': 'req_auth_401',
          },
        },
        statusCode: 401,
      );
    });

    final client = buildClient(
      adapter,
      onUnauthorized: () async {
        unauthorizedCalls++;
      },
    );

    // Public auth endpoints never attach stale Bearer or trigger logout
    await expectLater(
      () => client.post('/auth/login', body: {'email': 'a@b.com', 'password': 'x'}),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'INVALID_CREDENTIALS')),
    );
    expect(adapter.requests.last.headers.containsKey('Authorization'), isFalse);

    await expectLater(
      () => client.post('/auth/verify-otp', body: {'code': '000000'}),
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );

    await expectLater(
      () => client.get('/users/me', includeAuth: false),
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );

    // Protected endpoint when no token is stored also does not trigger logout
    await tokenStore.clearAccessToken();
    await expectLater(
      () => client.get('/users/me'),
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );

    expect(unauthorizedCalls, 0);
  });

  test('DELETE handles 204 No Content and empty response bodies cleanly',
      () async {
    var callIndex = 0;
    final adapter = _MockAdapter((_, __) async {
      callIndex++;
      if (callIndex == 1) {
        return ResponseBody.fromString('', 204);
      }
      return ResponseBody.fromString('', 200);
    });

    final client = buildClient(adapter);
    final r1 = await client.delete('/devices/fcm-token?fcm_token=tok1');
    expect(r1.data, isEmpty);

    final r2 = await client.delete('/users/me/payment-profile/qr');
    expect(r2.data, isEmpty);
  });

  test('connectionError on /auth/register throws Vietnamese NETWORK_ERROR',
      () async {
    final adapter = _MockAdapter((options, _) async {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'Connection refused',
      );
    });

    final client = buildClient(adapter);
    await expectLater(
      () => client.post('/auth/register', body: {'email': 'a@b.com'}),
      throwsA(
        isA<ApiError>()
            .having((e) => e.code, 'code', 'NETWORK_ERROR')
            .having(
              (e) => e.message,
              'message',
              allOf(
                contains('Không thể kết nối tới máy chủ'),
                isNot(contains('Connection refused')),
              ),
            ),
      ),
    );
  });

  test('AppConfig.forCurrentPlatform picks platform baseUrl and X-Client-Platform',
      () {
    final webCfg = AppConfig.forCurrentPlatform(
      platform: TargetPlatform.windows,
      isWeb: true,
    );
    expect(webCfg.baseUrl, 'http://localhost:8000/api/v1');
    expect(webCfg.clientPlatform, 'web-flutter');

    final desktopCfg = AppConfig.forCurrentPlatform(
      platform: TargetPlatform.windows,
      isWeb: false,
    );
    expect(desktopCfg.baseUrl, 'http://localhost:8000/api/v1');
    expect(desktopCfg.clientPlatform, 'desktop-flutter');

    final androidCfg = AppConfig.forCurrentPlatform(
      platform: TargetPlatform.android,
      isWeb: false,
    );
    expect(androidCfg.baseUrl, 'http://10.0.2.2:8000/api/v1');
    expect(androidCfg.clientPlatform, 'android-flutter');
  });

  test(
      'postMultipart with fileBytes overrides json BaseOptions contentType, sends image/png, and triggers onConnected',
      () async {
    var connectedCount = 0;
    final capturedBodyChunks = <int>[];
    String? capturedContentType;
    final adapter = _MockAdapter((options, _) async {
      capturedContentType = options.contentType;
      return _jsonBody({
        'data': {'uploaded': true},
        'meta': {
          'request_id': 'req_up_bytes',
          'server_time': '2026-11-25T10:00:00Z',
        },
      });
    });

    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://localhost:8000/api/v1',
        contentType: Headers.jsonContentType,
      ),
    )..httpClientAdapter = _CapturingAdapter(adapter, capturedBodyChunks);

    final client = DioApiClient(
      dio: dio,
      tokenStore: tokenStore,
      onConnected: () => connectedCount++,
    );

    final res = await client.postMultipart(
      '/users/me/payment-profile/qr',
      fileField: 'file',
      filePath: 'blob:http://localhost/qr-blob',
      fileBytes: const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
      fileName: 'qr_upload',
      idempotencyKey: 'qr-bytes-key',
    );

    expect(res.data['uploaded'], isTrue);
    expect(connectedCount, 1);
    expect(capturedContentType, startsWith('multipart/form-data'));
    final multipartText = latin1.decode(capturedBodyChunks).toLowerCase();
    expect(multipartText, contains('filename="qr_upload.png"'));
    expect(multipartText, contains('content-type: image/png'));
  });
}

class _CapturingAdapter implements HttpClientAdapter {
  final _MockAdapter inner;
  final List<int> bodyBytes;

  _CapturingAdapter(this.inner, this.bodyBytes);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bodyBytes.addAll(chunk);
      }
    }
    return inner.handler(options, null);
  }

  @override
  void close({bool force = false}) => inner.close(force: force);
}
