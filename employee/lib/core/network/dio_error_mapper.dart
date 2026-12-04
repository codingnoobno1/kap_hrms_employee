import 'package:dio/dio.dart';

import '../error/app_exception.dart';
import 'problem_details.dart';

/// Turns a [DioException] into an [AppException] with a message fit to show.
AppException mapDioException(
  DioException error, {
  String fallbackMessage = 'Something went wrong. Try again shortly.',
}) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.connectionError:
      return const NetworkException();
    case DioExceptionType.badCertificate:
      return const NetworkException('The server certificate was not trusted.');
    case DioExceptionType.cancel:
      return const NetworkException('The request was cancelled.');
    case DioExceptionType.badResponse:
    case DioExceptionType.unknown:
      break;
  }

  final response = error.response;
  if (response == null) return const NetworkException();

  final problem = ProblemDetails.fromResponseData(response.data);
  final status = response.statusCode;

  switch (status) {
    case 401:
      return UnauthorizedException(problem.message ?? const UnauthorizedException().message);
    case 403:
      return AccessDeniedException(
        problem.message ?? const AccessDeniedException().message,
        problem.permission,
      );
    case 404:
      return NotFoundException(problem.message ?? const NotFoundException().message);
    case 409:
    case 412:
      return ConflictException(problem.message ?? const ConflictException().message);
    case 501:
      return FeatureNotReadyException(
        problem.module ?? 'This feature',
        requiredComponents: problem.requiredComponents,
      );
    case 502:
    case 503:
    case 504:
      return const NetworkException('The Kapsons server is not answering right now.');
  }

  return ApiException(
    problem.message ?? fallbackMessage,
    statusCode: status,
    code: problem.code,
    errors: problem.errors,
  );
}
