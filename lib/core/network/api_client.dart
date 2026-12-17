import 'package:dio/dio.dart';
import '../../app/config/app_config.dart';
import '../errors/error_mapper.dart';
import '../security/token_storage.dart';
import 'session_refresh_coordinator.dart';
import 'api_route_resolver.dart';

class ApiResponse {
  const ApiResponse({required this.statusCode, required this.data});
  final int statusCode;
  final dynamic data;
}

class ApiClient {
  ApiClient({
    required AppConfig config,
    required TokenStorage tokenStorage,
    required void Function() onSessionExpired,
  }) : _dio = Dio(
          BaseOptions(
            baseUrl: config.apiOrigin,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            extra: AppConfig.isWebClient ? const {'withCredentials': true} : null,
          ),
        ) {
    final refreshDio = Dio(
      BaseOptions(
        baseUrl: config.apiOrigin,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {'Content-Type': 'application/json'},
        extra: AppConfig.isWebClient ? const {'withCredentials': true} : null,
      ),
    );
    final refreshCoordinator = SessionRefreshCoordinator(
      refreshDio: refreshDio,
      tokenStorage: tokenStorage,
      onSessionExpired: onSessionExpired,
    );
    _dio.interceptors.add(
      _AuthInterceptor(
        tokenStorage: tokenStorage,
        refreshCoordinator: refreshCoordinator,
        dio: _dio,
      ),
    );
  }

  final Dio _dio;

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final requestPath = ApiRouteResolver.resolve(path);
      final response = await _dio.post<dynamic>(
        requestPath,
        data: body,
        options: Options(
          headers: extraHeaders,
          extra: {
            'requiresAuth': requiresAuth,
            if (AppConfig.isWebClient) 'withCredentials': true,
          },
        ),
      );
      return _unwrapEnvelope(response.data);
    } on DioException catch (e) {
      throw ErrorMapper.fromDioException(e);
    }
  }

  Future<ApiResponse> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool requiresAuth = true,
  }) async {
    try {
      final requestPath = ApiRouteResolver.resolve(path);
      final response = await _dio.request<dynamic>(
        requestPath,
        data: body,
        queryParameters: query,
        options: Options(
          method: method.toUpperCase(),
          extra: {
            'requiresAuth': requiresAuth,
            if (AppConfig.isWebClient) 'withCredentials': true,
          },
        ),
      );
      final raw = response.data;
      dynamic payload = raw;
      if (raw is Map<String, dynamic>) {
        if (raw.containsKey('data')) {
          payload = raw['data'];
        } else if (raw.containsKey('result')) {
          payload = raw['result'];
        }
      }
      return ApiResponse(statusCode: response.statusCode ?? 0, data: payload);
    } on DioException catch (e) {
      throw ErrorMapper.fromDioException(e);
    }
  }

  Map<String, dynamic> _unwrapEnvelope(dynamic raw) {
    if (raw == null) return const {};
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) return raw['data'] as Map<String, dynamic>;
      if (raw['result'] is Map<String, dynamic>) return raw['result'] as Map<String, dynamic>;
      return raw;
    }
    return const {};
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor({
    required this._tokenStorage,
    required this._refreshCoordinator,
    required this._dio,
  });

  final TokenStorage _tokenStorage;
  final SessionRefreshCoordinator _refreshCoordinator;
  final Dio _dio;

  static const _excludedRefreshPaths = {
    '/api/v1/identity/login',
    '/api/v1/identity/password/change',
    '/api/v1/identity/mfa/totp/enrollment',
    '/api/v1/identity/mfa/totp/enrollment/verify',
    '/api/v1/identity/mfa/totp/login/verify',
    '/api/v1/identity/mfa/totp/login/verify/mobile',
    '/api/v1/identity/session/refresh',
    '/api/v1/identity/session/refresh/mobile',
    '/api/v1/identity/session/logout',
  };

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final requiresAuth = options.extra['requiresAuth'] as bool? ?? true;
    if (requiresAuth) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final alreadyRetried = err.requestOptions.extra['isRetry'] as bool? ?? false;
    final requiresAuth = err.requestOptions.extra['requiresAuth'] as bool? ?? true;

    if (statusCode == 401 && requiresAuth && !alreadyRetried && !_excludedRefreshPaths.contains(path)) {
      final refreshed = await _refreshCoordinator.refreshSession();
      if (refreshed) {
        final newToken = await _tokenStorage.getAccessToken();
        final retryOptions = err.requestOptions;
        retryOptions.extra['isRetry'] = true;
        if (newToken != null) retryOptions.headers['Authorization'] = 'Bearer $newToken';
        try {
          final clonedResponse = await _dio.fetch<dynamic>(retryOptions);
          return handler.resolve(clonedResponse);
        } on DioException catch (retryError) {
          return handler.next(retryError);
        }
      }
    }
    handler.next(err);
  }
}