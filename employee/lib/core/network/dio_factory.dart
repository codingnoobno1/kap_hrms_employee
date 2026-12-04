import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Creates a [Dio] pointed at the Kapsons API with JSON defaults.
Dio createDio(AppConfig config) => Dio(
      BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: config.connectTimeout,
        receiveTimeout: config.receiveTimeout,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
      ),
    );
