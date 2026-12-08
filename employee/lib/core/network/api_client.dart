import 'dart:math';

import 'package:dio/dio.dart';

import '../error/app_exception.dart';
import '../error/error_reporter.dart';
import '../json/json_reader.dart';
import 'dio_error_mapper.dart';

/// One page of a cursor-paged list.
class CursorPage<T> {
  const CursorPage({required this.items, this.nextCursor, this.hasMore = false});

  final List<T> items;
  final String? nextCursor;
  final bool hasMore;
}

/// The authenticated client every feature repository uses.
///
/// It unwraps the API's `{data, meta}` envelope, maps failures to [AppException]s, and
/// signs the user out when a 401 survives the interceptor's refresh-and-retry.
class ApiClient {
  ApiClient(this._dio, {required Future<void> Function() onSessionExpired})
      : _onSessionExpired = onSessionExpired;

  final Dio _dio;
  final Future<void> Function() _onSessionExpired;
  static final _random = Random.secure();

  /// GET returning a JSON object (the envelope's `data`).
  Future<JsonReader> getObject(String path, {Map<String, dynamic>? query}) async =>
      JsonReader(await _send(() => _dio.get<Object?>(path, queryParameters: query)));

  /// GET returning a JSON array.
  Future<List<JsonReader>> getList(String path, {Map<String, dynamic>? query}) async =>
      _asList(await _send(() => _dio.get<Object?>(path, queryParameters: query)));

  /// GET returning a `CursorPage` (`items`, `nextCursor`, `hasMore`).
  Future<CursorPage<T>> getPage<T>(
    String path,
    T Function(JsonReader json) parse, {
    Map<String, dynamic>? query,
  }) async {
    final page = await getObject(path, query: query);
    final cursor = page.stringOrNull('nextCursor');
    return CursorPage(
      items: page.objects('items').map(parse).toList(),
      nextCursor: cursor,
      hasMore: page.boolean('hasMore') && cursor != null && cursor.isNotEmpty,
    );
  }

  /// POST with an `Idempotency-Key`, so a retry over a flaky connection is not a second write.
  /// Reuse [idempotencyKey] across retries of the same user action.
  Future<JsonReader> post(String path, {Object? body, String? idempotencyKey}) async =>
      JsonReader(await _send(() => _dio.post<Object?>(
            path,
            data: body,
            options: Options(headers: {'Idempotency-Key': idempotencyKey ?? newIdempotencyKey()}),
          )));

  /// POST multipart/form-data (e.g. candidate onboarding document uploads).
  Future<JsonReader> postMultipart(String path, FormData data, {String? idempotencyKey}) async =>
      JsonReader(await _send(() => _dio.post<Object?>(
            path,
            data: data,
            options: Options(
              contentType: Headers.multipartFormDataContentType,
              headers: {'Idempotency-Key': idempotencyKey ?? newIdempotencyKey()},
            ),
          )));

  /// PUT (a full replace of the caller's own resource).
  Future<JsonReader> put(String path, {Object? body}) async => JsonReader(await _send(() => _dio.put<Object?>(
        path,
        data: body,
        options: Options(headers: {'Idempotency-Key': newIdempotencyKey()}),
      )));

  Future<void> delete(String path) async {
    await _send(() => _dio.delete<Object?>(
          path,
          options: Options(headers: {'Idempotency-Key': newIdempotencyKey()}),
        ));
  }

  static String newIdempotencyKey() =>
      List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      return _unwrap(response.data);
    } on DioException catch (e) {
      final error = mapDioException(e);
      if (error is UnauthorizedException) await _onSessionExpired();
      throw error;
    } on AppException {
      rethrow;
    } on Object catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'ApiClient');
      throw const ApiException('The server sent something the app could not read.');
    }
  }

  static Object? _unwrap(Object? body) {
    if (body is Map && body.containsKey('data') && (body.containsKey('meta') || body.length == 1)) {
      return body['data'];
    }
    return body;
  }

  static List<JsonReader> _asList(Object? data) {
    if (data is List) return data.whereType<Map<dynamic, dynamic>>().map(JsonReader.new).toList();
    if (data is Map && data['items'] is List) return _asList(data['items']);
    return const [];
  }
}
