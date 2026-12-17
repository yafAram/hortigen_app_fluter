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
  }) => _api.request(
        method,
        path,
        query: query,
        body: body,
        requiresAuth: requiresAuth,
      );
}

enum ApiEndpointPlatform { all, web, native }

class ApiEndpoint {
  const ApiEndpoint({
    required this.method,
    required this.path,
    required this.section,
    required this.description,
    this.requiresAuth = true,
    this.permission,
    this.bodyExample,
    this.queryExample,
    this.pathParameterHints = const {},
    this.platform = ApiEndpointPlatform.all,
  });

  final String method;
  /// Fastify route template. Dynamic segments intentionally use :name.
  final String path;
  final String section;
  final String description;
  final bool requiresAuth;
  final String? permission;
  final String? bodyExample;
  final String? queryExample;
  final Map<String, String> pathParameterHints;
  final ApiEndpointPlatform platform;

  List<String> get pathParameters =>
      RegExp(r':([A-Za-z][A-Za-z0-9_]*)')
          .allMatches(path)
          .map((match) => match.group(1)!)
          .toList(growable: false);
}

/// Contract inventory built from the route registrations in HORTIGEN Auth 0.4.1.
/// Health lives at the server root; other modules use /api/v1.
const apiEndpoints = <ApiEndpoint>[
  // Operational health routes: registered outside /api/v1.
  ApiEndpoint(
    method: 'GET',
    path: '/health/live',
    section: 'Salud del servicio',
    description: 'Comprueba que el proceso HTTP está activo.',
    requiresAuth: false,
  ),
  ApiEndpoint(
    method: 'GET',
    path: '/health/ready',
    section: 'Salud del servicio',
    description: 'Comprueba la disponibilidad de las dependencias configuradas. Puede responder 503 si la base de datos no está lista.',
    requiresAuth: false,
  ),

  // Identity, challenges, MFA and sessions.
  ApiEndpoint(
    method: 'POST',
    path: '/identity/login',
    section: 'Identidad y seguridad',
    description: 'Inicia sesión con correo y contraseña. Devuelve el siguiente desafío requerido; no necesariamente emite una sesión.',
    requiresAuth: false,
    bodyExample: '{\n  "email": "usuario@empresa.com",\n  "password": "CONTRASENA_DE_PRUEBA"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/password/change',
    section: 'Identidad y seguridad',
    description: 'Cambia la contraseña cuando el login devuelve un desafío PASSWORD_CHANGE.',
    requiresAuth: false,
    bodyExample: '{\n  "challengeToken": "PEGAR_CHALLENGE_TOKEN",\n  "newPassword": "NUEVA_CONTRASENA_DE_12_CARACTERES"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/mfa/totp/enrollment',
    section: 'Identidad y seguridad',
    description: 'Inicia el enrolamiento TOTP con un desafío MFA_ENROLLMENT válido.',
    requiresAuth: false,
    bodyExample: '{\n  "challengeToken": "PEGAR_CHALLENGE_TOKEN"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/mfa/totp/enrollment/verify',
    section: 'Identidad y seguridad',
    description: 'Confirma el primer código TOTP del proceso de enrolamiento.',
    requiresAuth: false,
    bodyExample: '{\n  "challengeToken": "PEGAR_CHALLENGE_TOKEN",\n  "code": "123456"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/mfa/totp/login/verify',
    section: 'Identidad y seguridad',
    description: 'Verifica el segundo factor en el flujo web. La renovación web usa cookie HttpOnly.',
    requiresAuth: false,
    platform: ApiEndpointPlatform.web,
    bodyExample: '{\n  "challengeToken": "PEGAR_CHALLENGE_TOKEN",\n  "code": "123456"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/mfa/totp/login/verify/mobile',
    section: 'Identidad y seguridad',
    description: 'Verifica el segundo factor para cliente móvil y devuelve los tokens de la sesión.',
    requiresAuth: false,
    platform: ApiEndpointPlatform.native,
    bodyExample: '{\n  "challengeToken": "PEGAR_CHALLENGE_TOKEN",\n  "code": "123456"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/session/refresh',
    section: 'Identidad y seguridad',
    description: 'Renueva la sesión web mediante la cookie hortigen_refresh. No acepta refreshToken en el body.',
    requiresAuth: false,
    platform: ApiEndpointPlatform.web,
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/session/refresh/mobile',
    section: 'Identidad y seguridad',
    description: 'Renueva la sesión nativa mediante el refreshToken almacenado de forma segura.',
    requiresAuth: false,
    platform: ApiEndpointPlatform.native,
    bodyExample: '{\n  "refreshToken": "PEGAR_REFRESH_TOKEN"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/session/logout',
    section: 'Identidad y seguridad',
    description: 'Cierra la sesión del JWT autenticado y revoca esa sesión en el backend.',
    requiresAuth: true,
  ),

  // User administration endpoints.
  ApiEndpoint(
    method: 'GET',
    path: '/identity/users',
    section: 'Usuarios',
    description: 'Consulta usuarios dentro del alcance jerárquico del actor.',
    permission: 'users.read',
    queryExample: '{\n  "page": "1",\n  "pageSize": "20"\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/identity/users',
    section: 'Usuarios',
    description: 'Crea un usuario bajo la responsabilidad del actor. El nuevo usuario debe completar el flujo de primer acceso.',
    permission: 'users.create',
    bodyExample: '{\n  "email": "nuevo@empresa.com",\n  "displayName": "Nombre Apellido",\n  "temporaryPassword": "TEMPORAL_DE_12_CARACTERES"\n}',
  ),
  ApiEndpoint(
    method: 'GET',
    path: '/identity/users/:userId',
    section: 'Usuarios',
    description: 'Consulta el detalle de un usuario dentro del alcance permitido.',
    permission: 'users.read',
    pathParameterHints: {'userId': 'UUID del usuario'},
  ),
  ApiEndpoint(
    method: 'PATCH',
    path: '/identity/users/:userId',
    section: 'Usuarios',
    description: 'Actualiza correo y/o nombre visible del usuario.',
    permission: 'users.update',
    pathParameterHints: {'userId': 'UUID del usuario'},
    bodyExample: '{\n  "displayName": "Nombre actualizado"\n}',
  ),
  ApiEndpoint(
    method: 'PATCH',
    path: '/identity/users/:userId/status',
    section: 'Usuarios',
    description: 'Suspende o reactiva una cuenta. Los cambios pueden revocar sesiones.',
    permission: 'users.suspend',
    pathParameterHints: {'userId': 'UUID del usuario'},
    bodyExample: '{\n  "status": "SUSPENDED"\n}',
  ),

  // Access / roles.
  ApiEndpoint(
    method: 'GET',
    path: '/access/roles',
    section: 'Roles y acceso',
    description: 'Consulta el catálogo de roles que el actor puede visualizar.',
    permission: 'roles.read',
  ),
  ApiEndpoint(
    method: 'GET',
    path: '/access/roles/:roleId',
    section: 'Roles y acceso',
    description: 'Consulta el detalle de un rol por su identificador numérico.',
    permission: 'roles.read',
    pathParameterHints: {'roleId': 'ID numérico del rol'},
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/access/roles',
    section: 'Roles y acceso',
    description: 'Crea un rol personalizado. primaryAreaCode debe coincidir con un código de área existente; los permisos solicitados deben estar entre los del actor.',
    permission: 'roles.create',
    bodyExample: '{\n  "code": "SUPERVISOR_CAMPO",\n  "name": "Supervisor de campo",\n  "description": "Consulta de operación",\n  "primaryAreaCode": "CODIGO_AREA_EXISTENTE",\n  "permissions": ["users.read", "organization.read"],\n  "grantableBy": ["ADMINISTRATOR"]\n}',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/access/users/:userId/roles',
    section: 'Roles y acceso',
    description: 'Asigna un rol permitido a un usuario dentro del alcance del actor.',
    permission: 'roles.assign',
    pathParameterHints: {'userId': 'UUID del usuario'},
    bodyExample: '{\n  "roleCode": "OPERATOR"\n}',
  ),
  ApiEndpoint(
    method: 'DELETE',
    path: '/access/users/:userId/roles/:assignmentId',
    section: 'Roles y acceso',
    description: 'Revoca una asignación específica de rol.',
    permission: 'roles.revoke',
    pathParameterHints: {
      'userId': 'UUID del usuario',
      'assignmentId': 'UUID de la asignación de rol',
    },
  ),

  // Organization structure and assignment.
  ApiEndpoint(
    method: 'GET',
    path: '/organization/areas',
    section: 'Organización',
    description: 'Consulta las áreas visibles para el actor.',
    permission: 'organization.read',
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/organization/areas',
    section: 'Organización',
    description: 'Crea un área organizacional.',
    permission: 'organization.manage',
    bodyExample: '{\n  "code": "PRODUCCION",\n  "name": "Producción",\n  "description": "Área de producción"\n}',
  ),
  ApiEndpoint(
    method: 'GET',
    path: '/organization/areas/:areaId',
    section: 'Organización',
    description: 'Consulta el detalle de un área.',
    permission: 'organization.read',
    pathParameterHints: {'areaId': 'UUID del área'},
  ),
  ApiEndpoint(
    method: 'PATCH',
    path: '/organization/areas/:areaId',
    section: 'Organización',
    description: 'Actualiza nombre, descripción o estado de un área.',
    permission: 'organization.manage',
    pathParameterHints: {'areaId': 'UUID del área'},
    bodyExample: '{\n  "name": "Producción agrícola",\n  "isActive": true\n}',
  ),
  ApiEndpoint(
    method: 'GET',
    path: '/organization/areas/:areaId/sections',
    section: 'Organización',
    description: 'Consulta las secciones de un área.',
    permission: 'organization.read',
    pathParameterHints: {'areaId': 'UUID del área'},
  ),
  ApiEndpoint(
    method: 'POST',
    path: '/organization/areas/:areaId/sections',
    section: 'Organización',
    description: 'Crea una sección dentro de un área.',
    permission: 'organization.manage',
    pathParameterHints: {'areaId': 'UUID del área'},
    bodyExample: '{\n  "code": "INVERNADEROS",\n  "name": "Invernaderos"\n}',
  ),
  ApiEndpoint(
    method: 'PATCH',
    path: '/organization/sections/:sectionId',
    section: 'Organización',
    description: 'Actualiza los datos de una sección.',
    permission: 'organization.manage',
    pathParameterHints: {'sectionId': 'UUID de la sección'},
    bodyExample: '{\n  "description": "Naves 1 a 4"\n}',
  ),
  ApiEndpoint(
    method: 'GET',
    path: '/organization/areas/:areaId/members',
    section: 'Organización',
    description: 'Consulta los miembros asignados a un área.',
    permission: 'organization.read',
    pathParameterHints: {'areaId': 'UUID del área'},
  ),
  ApiEndpoint(
    method: 'PUT',
    path: '/organization/users/:userId/assignment',
    section: 'Organización',
    description: 'Asigna un usuario a un área y, cuando corresponde, a una sección. AREA_MANAGER no lleva sectionId.',
    permission: 'organization.assign',
    pathParameterHints: {'userId': 'UUID del usuario'},
    bodyExample: '{\n  "areaId": "UUID_DEL_AREA",\n  "sectionId": "UUID_DE_LA_SECCION",\n  "position": "EMPLOYEE"\n}',
  ),
  ApiEndpoint(
    method: 'DELETE',
    path: '/organization/users/:userId/assignment',
    section: 'Organización',
    description: 'Retira la asignación organizacional de un usuario.',
    permission: 'organization.assign',
    pathParameterHints: {'userId': 'UUID del usuario'},
  ),
];
