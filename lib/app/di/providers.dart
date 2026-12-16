import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/network/session_refresh_coordinator.dart';
import '../../core/security/biometric_service.dart';
import '../../core/security/token_storage.dart';
import '../../core/utils/totp_launcher_service.dart';
import '../../features/authentication/data/datasources/authentication_remote_datasource.dart';
import '../../features/authentication/presentation/viewmodels/auth_notifier.dart';
import '../../features/users/data/users_repository.dart';
import '../../features/administration/data/admin_repository.dart';
import '../config/app_config.dart';

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());
final tokenStorageProvider = Provider<TokenStorage>((ref) => AppConfig.isWebClient ? WebMemoryTokenStorage() : NativeSecureTokenStorage());
final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());
final totpLauncherServiceProvider = Provider<TotpLauncherService>((ref) => const TotpLauncherService());

final refreshCoordinatorProvider = Provider<SessionRefreshCoordinator>((ref) {
  final config = ref.watch(appConfigProvider);
  final storage = ref.watch(tokenStorageProvider);
  final refreshDio = Dio(BaseOptions(
    baseUrl: config.apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: const {'Content-Type': 'application/json'},
    extra: AppConfig.isWebClient ? const {'withCredentials': true} : null,
  ));
  return SessionRefreshCoordinator(
    refreshDio: refreshDio,
    tokenStorage: storage,
    config: config,
    onSessionExpired: () => ref.read(authProvider.notifier).markSessionExpired(),
  );
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    onSessionExpired: () => ref.read(authProvider.notifier).markSessionExpired(),
  );
});

final authRemoteDataSourceProvider = Provider<AuthenticationRemoteDataSource>((ref) {
  return AuthenticationRemoteDataSource(apiClient: ref.watch(apiClientProvider));
});

final usersRepositoryProvider = Provider<UsersRepository>((ref) => UsersRepository(apiClient: ref.watch(apiClientProvider)));
final adminRepositoryProvider = Provider<AdminRepository>((ref) => AdminRepository(ref.watch(apiClientProvider)));
