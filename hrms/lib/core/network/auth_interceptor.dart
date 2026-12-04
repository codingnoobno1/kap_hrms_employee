import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'token_refresher.dart';

/// Adds the bearer token to every request and, on a 401, refreshes once and retries.
///
/// It is a [QueuedInterceptor], so concurrent 401s are handled one at a time: the first
/// refreshes, the rest see the new token and just retry. That matters because the server
/// rotates refresh tokens; a second refresh with the old token would fail.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required TokenRefresher Function() refresher,
    required Dio retryClient,
  })  : _tokenStorage = tokenStorage,
        _refresher = refresher,
        _retryClient = retryClient;

  /// Set on [RequestOptions.extra] to send a request without a bearer token.
  static const skipAuth = 'skipAuth';
  static const _retried = 'authRetried';

  final TokenStorage _tokenStorage;
  final TokenRefresher Function() _refresher;

  /// A client without this interceptor. Retrying through the same queued interceptor
  /// would deadlock if the retry also returned 401.
  final Dio _retryClient;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[skipAuth] == true) return handler.next(options);

    var tokens = await _tokenStorage.read();
    if (tokens == null) return handler.next(options);

    var accessToken = tokens.accessToken;
    if (tokens.isExpired) {
      accessToken = await _refresher().refreshAccessToken() ?? accessToken;
    }

    options.headers['Authorization'] = 'Bearer $accessToken';
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final sentAuth = request.headers['Authorization'];

    if (err.response?.statusCode != 401 || request.extra[_retried] == true || sentAuth == null) {
      return handler.next(err);
    }

    // Another request may have refreshed while this one waited in the queue.
    final current = await _tokenStorage.read();
    String? fresh;
    if (current != null && 'Bearer ${current.accessToken}' != sentAuth) {
      fresh = current.accessToken;
    } else {
      fresh = await _refresher().refreshAccessToken();
    }

    if (fresh == null) return handler.next(err);

    request.headers['Authorization'] = 'Bearer $fresh';
    request.extra[_retried] = true;

    try {
      handler.resolve(await _retryClient.fetch<dynamic>(request));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
