import 'package:equatable/equatable.dart';

class AppException extends Equatable implements Exception {
  const AppException({
    required this.userMessage,
    this.errorCode,
    this.statusCode,
    this.requestId,
    this.retryAfterSeconds,
    this.isSessionExpired = false,
  });

  final String userMessage;
  final String? errorCode;
  final int? statusCode;
  final String? requestId;
  final int? retryAfterSeconds;
  final bool isSessionExpired;

  @override
  List<Object?> get props => [
        userMessage,
        errorCode,
        statusCode,
        requestId,
        retryAfterSeconds,
        isSessionExpired,
      ];
}