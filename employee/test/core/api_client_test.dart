import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/network/api_client.dart';

/// Answers every request with one canned response.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    last = options;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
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
  late int expired;

  ApiClient clientFor(int status, Object? body, [void Function(_FakeAdapter)? capture]) {
    final adapter = _FakeAdapter(status, body);
    capture?.call(adapter);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/'))..httpClientAdapter = adapter;
    return ApiClient(dio, onSessionExpired: () async => expired++);
  }

  setUp(() => expired = 0);

  test('unwraps the {data, meta} envelope', () async {
    final json = await clientFor(200, {
      'data': {'value': 42},
      'meta': {'correlationId': 'x'},
    }).getObject('any');
    expect(json.integer('value'), 42);
  });

  test('reads a cursor page', () async {
    final page = await clientFor(200, {
      'data': {
        'items': [
          {'id': 'a'},
          {'id': 'b'},
        ],
        'nextCursor': 'c2',
        'hasMore': true,
      },
      'meta': {},
    }).getPage('any', (j) => j.string('id'));
    expect(page.items, ['a', 'b']);
    expect(page.hasMore, isTrue);
    expect(page.nextCursor, 'c2');
  });

  test('501 becomes FeatureNotReadyException naming the module', () async {
    final call = clientFor(501, {'title': 'Not ready', 'code': 'FEATURE_NOT_READY', 'module': 'Payroll'}).getObject('any');
    await expectLater(call, throwsA(isA<FeatureNotReadyException>().having((e) => e.module, 'module', 'Payroll')));
  });

  test('403 becomes AccessDeniedException with the server message', () async {
    final call = clientFor(403, {'detail': 'Not for you.'}).getObject('any');
    await expectLater(call, throwsA(isA<AccessDeniedException>().having((e) => e.message, 'message', 'Not for you.')));
  });

  test('a 401 that reaches the client signs the session out', () async {
    await expectLater(clientFor(401, null).getObject('any'), throwsA(isA<UnauthorizedException>()));
    expect(expired, 1);
  });

  test('400 carries the validation errors', () async {
    final call = clientFor(400, {
      'title': 'Invalid',
      'errors': {
        'from': ['Pick a date.'],
      },
    }).getObject('any');
    await expectLater(call, throwsA(isA<ApiException>().having((e) => e.errors, 'errors', ['Pick a date.'])));
  });

  test('503 reads as offline', () async {
    await expectLater(clientFor(503, null).getObject('any'), throwsA(isA<NetworkException>()));
  });

  test('POST sends an Idempotency-Key, reusing the one given', () async {
    late _FakeAdapter adapter;
    await clientFor(200, {'data': {}, 'meta': {}}, (a) => adapter = a).post('any', idempotencyKey: 'k1');
    expect(adapter.last!.headers['Idempotency-Key'], 'k1');
  });
}
