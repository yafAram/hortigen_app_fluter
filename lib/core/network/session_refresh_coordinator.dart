
import 'dart:async';

import 'package:dio/dio.dart';

import '../../app/config/app_config.dart';

import '../security/token_storage.dart';
import 'api_route_resolver.dart';

class SessionRefreshCoordinator {
  SessionRefreshCoordinator({
    required this._refreshDio,
    required this._tokenStorage,
    required this._onSessionExpired,
  });

  final Dio _refreshDio;
  final TokenStorage _tokenStorage;
  final void Function() _onSessionExpired;

  Completer<bool>? _activeRefreshCompleter;

  Future<bool> refreshSession() async {
    // Evita solicitudes simultáneas de renovación.
    final active = _activeRefreshCompleter;
    if (active != null) return active.future;

    final completer = Completer<bool>();
    _activeRefreshCompleter = completer;

    try {
      final success = AppConfig.isWebClient
          ? await _refreshWebSession()
          : await _refreshNativeSession();

      completer.complete(success);
      return success;
    } on DioException catch (error) {
      // Solo consideramos expirada o inválida la sesión
      // cuando el backend rechaza explícitamente el refresh token.
      if (error.response?.statusCode == 401) {
        await _handleFailure();
      }

      // Errores 404, 500, timeout o problemas de red
      // no deben borrar las credenciales almacenadas.
      completer.complete(false);
      return false;
    } catch (_) {
      // Un error inesperado no demuestra que el token expiró.
      completer.complete(false);
      return false;
    } finally {
      _activeRefreshCompleter = null;
    }
  }

  Future<bool> _refreshWebSession() async {
    final response = await _refreshDio.post<dynamic>(
      ApiRouteResolver.resolve('/identity/session/refresh'),
      options: Options(
        headers: const {'Cache-Control': 'no-cache'},
        extra: const {'withCredentials': true},
      ),
    );

    return _persistExtractedTokens(response.data);
  }

  Future<bool> _refreshNativeSession() async {
    final currentRefreshToken =
        await _tokenStorage.getRefreshToken();

    if (currentRefreshToken == null ||
        currentRefreshToken.isEmpty) {
      return false;
    }

    final response = await _refreshDio.post<dynamic>(
      ApiRouteResolver.resolve('/identity/session/refresh/mobile'),
      data: {
        'refreshToken': currentRefreshToken,
      },
    );

    return _persistExtractedTokens(response.data);
  }

  Future<bool> _persistExtractedTokens(dynamic rawData) async {
    if (rawData is! Map<String, dynamic>) return false;

    final payload =
        (rawData['data'] as Map<String, dynamic>?) ??
        (rawData['result'] as Map<String, dynamic>?) ??
        rawData;

    final newAccessToken =
        payload['accessToken']?.toString();

    if (newAccessToken == null || newAccessToken.isEmpty) {
      return false;
    }

    final previous = await _tokenStorage.getCredentials();

    await _tokenStorage.saveCredentials(
      SessionCredentials(
        accessToken: newAccessToken,
        refreshToken:
            payload['refreshToken']?.toString() ??
            previous?.refreshToken,
        sessionId:
            payload['sessionId']?.toString() ??
            previous?.sessionId,
        userId:
            payload['userId']?.toString() ??
            previous?.userId,
        userEmail: previous?.userEmail,
      ),
    );

    return true;
  }

  Future<void> _handleFailure() async {
    await _tokenStorage.clearAll();
    _onSessionExpired();
  }
}
