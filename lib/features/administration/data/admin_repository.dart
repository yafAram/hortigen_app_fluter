import '../../../core/network/api_client.dart';

class AdminRepository {
  AdminRepository(this._api);
  final ApiClient _api;

  Future<ApiResponse> call({
    required String method,
    required String path,
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) => _api.request(method, path, query: query, body: body, requiresAuth: requiresAuth);
}

class ApiEndpoint {
  const ApiEndpoint(this.method, this.path, this.description, {this.bodyExample, this.queryExample});
  final String method;
  final String path;
  final String description;
  final String? bodyExample;
  final String? queryExample;
}

const apiEndpoints = <ApiEndpoint>[
  ApiEndpoint('GET', '/health/live', 'Disponibilidad del proceso'),
  ApiEndpoint('GET', '/health/ready', 'Disponibilidad de dependencias'),
  ApiEndpoint('POST', '/identity/login', 'Inicio de sesión', bodyExample: '{"email":"usuario@empresa.com","password":"Contraseña"}'),
  ApiEndpoint('POST', '/identity/password/change', 'Cambio de contraseña por desafío', bodyExample: '{"challengeToken":"TOKEN","newPassword":"Nueva-Contraseña-Segura"}'),
  ApiEndpoint('POST', '/identity/mfa/totp/enrollment', 'Iniciar enrolamiento TOTP', bodyExample: '{"challengeToken":"TOKEN"}'),
  ApiEndpoint('POST', '/identity/mfa/totp/enrollment/verify', 'Verificar enrolamiento TOTP', bodyExample: '{"challengeToken":"TOKEN","code":"123456"}'),
  ApiEndpoint('POST', '/identity/mfa/totp/login/verify', 'Verificar TOTP web', bodyExample: '{"challengeToken":"TOKEN","code":"123456"}'),
  ApiEndpoint('POST', '/identity/mfa/totp/login/verify/mobile', 'Verificar TOTP móvil', bodyExample: '{"challengeToken":"TOKEN","code":"123456"}'),
  ApiEndpoint('POST', '/identity/session/refresh', 'Renovar sesión web mediante cookie segura'),
  ApiEndpoint('POST', '/identity/session/refresh/mobile', 'Renovar sesión móvil', bodyExample: '{"refreshToken":"TOKEN"}'),
  ApiEndpoint('POST', '/identity/session/logout', 'Cerrar sesión'),
  ApiEndpoint('GET', '/identity/users', 'Consultar usuarios', queryExample: '{"page":"1","pageSize":"20"}'),
  ApiEndpoint('POST', '/identity/users', 'Crear usuario', bodyExample: '{"email":"nuevo@empresa.com","displayName":"Nombre Apellido","temporaryPassword":"Temporal-Segura-2026!"}'),
  ApiEndpoint('GET', '/identity/users/{userId}', 'Detalle de usuario'),
  ApiEndpoint('PATCH', '/identity/users/{userId}', 'Editar usuario', bodyExample: '{"displayName":"Nombre actualizado"}'),
  ApiEndpoint('PATCH', '/identity/users/{userId}/status', 'Suspender o reactivar usuario', bodyExample: '{"status":"SUSPENDED"}'),
  ApiEndpoint('GET', '/access/roles', 'Consultar catálogo de roles'),
  ApiEndpoint('GET', '/access/roles/{roleId}', 'Detalle de rol'),
  ApiEndpoint('POST', '/access/roles', 'Crear rol', bodyExample: '{"code":"SUPERVISOR_CAMPO","name":"Supervisor de campo","description":"Consulta de operación","primaryAreaCode":"organization","permissions":["users.read","organization.read"],"grantableBy":["ADMINISTRATOR"]}'),
  ApiEndpoint('POST', '/access/users/{userId}/roles', 'Asignar rol', bodyExample: '{"roleCode":"MANAGER"}'),
  ApiEndpoint('DELETE', '/access/users/{userId}/roles/{assignmentId}', 'Revocar rol'),
  ApiEndpoint('GET', '/organization/areas', 'Consultar áreas'),
  ApiEndpoint('POST', '/organization/areas', 'Crear área', bodyExample: '{"code":"PRODUCCION","name":"Producción","description":"Área de producción"}'),
  ApiEndpoint('GET', '/organization/areas/{areaId}', 'Detalle de área'),
  ApiEndpoint('PATCH', '/organization/areas/{areaId}', 'Editar área', bodyExample: '{"name":"Producción agrícola","isActive":true}'),
  ApiEndpoint('GET', '/organization/areas/{areaId}/sections', 'Consultar secciones'),
  ApiEndpoint('POST', '/organization/areas/{areaId}/sections', 'Crear sección', bodyExample: '{"code":"INVERNADEROS","name":"Invernaderos"}'),
  ApiEndpoint('PATCH', '/organization/sections/{sectionId}', 'Editar sección', bodyExample: '{"description":"Naves 1 a 4"}'),
  ApiEndpoint('GET', '/organization/areas/{areaId}/members', 'Consultar miembros del área'),
  ApiEndpoint('PUT', '/organization/users/{userId}/assignment', 'Asignar usuario a área/sección', bodyExample: '{"areaId":"UUID","sectionId":"UUID","position":"EMPLOYEE"}'),
  ApiEndpoint('DELETE', '/organization/users/{userId}/assignment', 'Retirar asignación organizacional'),
];
