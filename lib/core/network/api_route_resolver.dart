/// Resolves the API route spaces used by HORTIGEN Auth 0.4.1.
///
/// Health routes are mounted at the server root. Identity, access and
/// organization routes are mounted below /api/v1.
class ApiRouteResolver {
  const ApiRouteResolver._();

  static const String apiPrefix = '/api/v1';

  static String resolve(String endpointPath) {
    final value = endpointPath.trim();
    if (value.isEmpty) {
      throw ArgumentError.value(endpointPath, 'endpointPath', 'La ruta no puede estar vacía.');
    }

    if (value.startsWith('http://') || value.startsWith('https://')) {
      throw ArgumentError.value(endpointPath, 'endpointPath', 'Usa una ruta relativa, no una URL completa.');
    }

    final normalized = value.startsWith('/') ? value : '/$value';

    if (normalized == '/health' || normalized.startsWith('/health/')) {
      return normalized;
    }

    if (normalized == apiPrefix || normalized.startsWith('$apiPrefix/')) {
      return normalized;
    }

    return '$apiPrefix$normalized';
  }
}
