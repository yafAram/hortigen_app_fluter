import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

enum AppEnvironment { development, staging, production }

class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.apiBaseUrl,
    required this.webOrigin,
  });

  final AppEnvironment environment;
  final String apiBaseUrl;
  final String webOrigin;

  /// Origin of the API server without the /api/v1 route prefix.
  /// Dio receives this origin and ApiRouteResolver adds the correct path.
  String get apiOrigin {
    final uri = Uri.parse(apiBaseUrl);
    var path = uri.path;
    if (path.endsWith('/')) path = path.substring(0, path.length - 1);
    if (path.endsWith('/api/v1')) {
      path = path.substring(0, path.length - '/api/v1'.length);
    }
    return uri.replace(path: path).toString().replaceFirst(RegExp(r'/$'), '');
  }

  static bool get isNativeClient =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isWindows || Platform.isMacOS);
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static bool get isWebClient => kIsWeb;

  factory AppConfig.fromEnvironment() {
    const envName = String.fromEnvironment('APP_ENV', defaultValue: 'development');
    const customBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    const customWebOrigin = String.fromEnvironment(
      'WEB_ORIGIN',
      defaultValue: 'http://localhost:5173',
    );

    final environment = switch (envName.toLowerCase()) {
      'production' => AppEnvironment.production,
      'staging' => AppEnvironment.staging,
      _ => AppEnvironment.development,
    };

    final resolvedBaseUrl = customBaseUrl.isNotEmpty
        ? customBaseUrl
        : _defaultBaseUrlFor(environment);

    if (environment == AppEnvironment.production &&
        !resolvedBaseUrl.startsWith('https://')) {
      throw StateError('Producción exige HTTPS obligatorio.');
    }

    return AppConfig._(
      environment: environment,
      apiBaseUrl: resolvedBaseUrl,
      webOrigin: customWebOrigin,
    );
  }

  static String _defaultBaseUrlFor(AppEnvironment env) {
    switch (env) {
      case AppEnvironment.production:
        return 'https://api.hortigen.com/api/v1';
      case AppEnvironment.staging:
        return 'https://staging-api.hortigen.com/api/v1';
      case AppEnvironment.development:
        if (!kIsWeb && Platform.isAndroid) {
          return 'http://192.168.10.156:3070/api/v1';
        }
        if (kIsWeb) {
          return 'http://192.168.10.156:3070/api/v1';
        }
        return 'http://192.168.10.156:3070/api/v1';
    }
  }
}