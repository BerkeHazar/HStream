import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

/// HStream için ortak Dio istemcisi üretir: zaman aşımları, gzip ve
/// üstel geri çekilmeli yeniden deneme.
Dio createHStreamDio({List<Interceptor> extraInterceptors = const []}) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 30),
      followRedirects: true,
      maxRedirects: 5,
      headers: const {
        HttpHeaders.acceptEncodingHeader: 'gzip',
        HttpHeaders.userAgentHeader: 'HStream/2.0 (Android)',
      },
    ),
  );
  dio.interceptors.add(HStreamRetryInterceptor(dio: dio));
  dio.interceptors.addAll(extraInterceptors);
  return dio;
}

/// GET isteklerini geçici ağ hatalarında yeniden dener.
class HStreamRetryInterceptor extends Interceptor {
  HStreamRetryInterceptor({
    required this.dio,
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 400),
    this.retryStatusCodes = const {408, 429, 500, 502, 503, 504},
  });

  final Dio dio;
  final int maxAttempts;
  final Duration baseDelay;
  final Set<int> retryStatusCodes;

  static const _attemptKey = 'hstream_retry_attempt';

  bool _shouldRetry(DioException error) {
    final options = error.requestOptions;
    if (options.method.toUpperCase() != 'GET') return false;
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.unknown:
        final cause = error.error;
        return cause is SocketException || cause is TimeoutException;
      case DioExceptionType.badResponse:
        final code = error.response?.statusCode ?? 0;
        return retryStatusCodes.contains(code);
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.transformTimeout:
        return false;
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final attempt = (err.requestOptions.extra[_attemptKey] as int?) ?? 0;
    if (attempt >= maxAttempts || !_shouldRetry(err)) {
      handler.next(err);
      return;
    }
    final delay = baseDelay * (1 << attempt);
    await Future<void>.delayed(delay);
    final options = err.requestOptions;
    options.extra[_attemptKey] = attempt + 1;
    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
