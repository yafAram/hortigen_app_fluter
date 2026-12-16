import 'package:dio/dio.dart';
import 'app_exception.dart';

class ErrorMapper {
  const ErrorMapper._();

  static AppException fromDioException(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const AppException(
        userMessage: 'El servidor tardó demasiado en responder. Verifica tu conexión.',
        statusCode: 504,
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const AppException(
        userMessage: 'No se pudo conectar con el servidor de HORTIGEN. Revisa tu red.',
      );
    }
    final response = error.response;
    if (response == null) {
      return const AppException(userMessage: 'Error inesperado de comunicación.');
    }
    return fromHttpResponse(
      statusCode: response.statusCode,
      data: response.data,
      headers: response.headers.map,
    );
  }

  static AppException fromHttpResponse({
    required int? statusCode,
    dynamic data,
    Map<String, List<String>>? headers,
  }) {
    String? serverError;
    String? serverMessage;
    String? requestId;

    if (data is Map<String, dynamic>) {
      serverError = data['error']?.toString();
      serverMessage = data['message']?.toString();
      requestId = data['requestId']?.toString();
    }
    requestId ??= headers?['x-request-id']?.firstOrNull;

    int? retryAfter;
    final retryHeader = headers?['retry-after']?.firstOrNull;
    if (retryHeader != null) retryAfter = int.tryParse(retryHeader);

    final friendlyMessage = switch (statusCode) {
      400 => serverMessage ?? 'Los datos enviados no son válidos.',
      401 => serverMessage ?? 'Tu sesión no es válida o ha expirado.',
      403 => serverMessage ?? 'No tienes permisos suficientes para esta operación.',
      404 => serverMessage ?? 'El recurso solicitado no existe.',
      409 => serverMessage ?? 'Conflicto con los datos registrados.',
      422 => serverMessage ?? 'Error de validación en los campos.',
      429 => retryAfter != null
          ? 'Demasiados intentos. Espera $retryAfter segundos.'
          : 'Demasiados intentos realizados. Espera un momento.',
      500 => 'Error interno del servidor. Intenta más tarde.',
      502 || 503 => 'Servicio no disponible temporalmente.',
      504 => 'Tiempo de espera agotado.',
      _ => serverMessage ?? 'Error inesperado al procesar la solicitud.',
    };

    return AppException(
      userMessage: friendlyMessage,
      errorCode: serverError,
      statusCode: statusCode,
      requestId: requestId,
      retryAfterSeconds: retryAfter,
      isSessionExpired: statusCode == 401,
    );
  }
}