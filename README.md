# HORTIGEN Flutter — integración API Auth 0.4.1

## Configuración de API

La URL base ahora apunta a la raíz de la API (`/api/v1`), porque la versión 0.4.1 separa los módulos `identity`, `access` y `organization`.

Desarrollo (valor predeterminado): `http://192.168.10.135:3070/api/v1`

Para sobrescribirla:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.10.135:3070/api/v1
```

Para un emulador Android, sustituye la IP por la dirección que pueda alcanzar el emulador (por ejemplo, `10.0.2.2` cuando el backend corre en el host). Para un teléfono físico, utiliza la IP LAN del equipo que ejecuta la API y asegúrate de que ambos dispositivos estén en la misma red.

Para Flutter Web, agrega el origen real de desarrollo/producción a `WEB_ALLOWED_ORIGINS` en el backend (incluyendo esquema y puerto, sin barra final). El refresh web usa cookie `HttpOnly`; el navegador debe enviar el `Origin` permitido.

Producción exige HTTPS:

```powershell
flutter build apk --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://api.tudominio.com/api/v1
```

No se incluyen claves, contraseñas, tokens ni archivos `.env` del backend en esta aplicación.

## Cambios incluidos

- API base actualizada a `/api/v1`; los endpoints de identidad ahora se llaman con prefijo `/identity`.
- `ApiClient` admite GET, POST, PATCH, PUT y DELETE, parámetros query y cuerpos JSON.
- Explorador autenticado con los 31 endpoints documentados en la API 0.4.1: health, identity, usuarios, roles y organización.
- Panel de administración que decodifica los roles y permisos del JWT para mostrar el acceso efectivo de la sesión. Esto solo controla la presentación; la autorización real siempre la aplica el backend.
- La creación de usuarios existente utiliza `POST /identity/users`.
- Dashboard que oculta accesos de administración y creación de usuarios cuando el JWT no contiene los permisos correspondientes.
- Biometría multiplataforma para los targets nativos configurados. El refresh token se mantiene en almacenamiento seguro del sistema.
- Al abrir la aplicación, si hay biometría disponible se exige desbloqueo biométrico antes de renovar la sesión. Si no hay biometría, se limpian las credenciales persistidas y se exige iniciar sesión con contraseña y TOTP.
- La renovación automática durante una sesión ya desbloqueada sigue usando el endpoint móvil de refresh; el servidor rota y valida la sesión.
- Permiso `USE_BIOMETRIC` e INTERNET añadidos a Android. El tráfico HTTP claro queda habilitado únicamente en el manifiesto de debug.

## Prueba de endpoints

En el panel, abre **Administración y pruebas**. Selecciona la operación, sustituye los marcadores `{userId}`, `{areaId}`, `{sectionId}`, `{roleId}` o `{assignmentId}` por identificadores reales y completa el JSON. Las peticiones protegidas llevan el access token de la sesión actual.

Los errores 401, 403, 404, 409, 429 y 503 son resultados válidos de prueba y deben interpretarse según el contrato de la API. No se debe intentar eludir un 403 desde Flutter.

## Permisos y alcance

El panel lee `roles` y `permissions` del JWT. Por eso, después de cambiar roles o asignaciones, vuelve a iniciar sesión para obtener un token actualizado. El backend sigue siendo la autoridad final: valida cada permiso y el alcance jerárquico de usuarios. La aplicación no confía en el rol mostrado en pantalla como mecanismo de seguridad.

## Limitaciones detectadas en el contrato API entregado

La versión 0.4.1 no expone endpoints para:
- Cambiar contraseña desde una sesión autenticada con contraseña actual.
- Volver a enrolar, consultar o desactivar TOTP desde una sesión ya iniciada.
- Consultar un perfil propio sin el permiso `users.read`.
- Consultar auditoría o administrar el catálogo de permisos.

Las pantallas correspondientes no envían peticiones inventadas. El cambio de contraseña obligatorio durante el desafío inicial y el enrolamiento TOTP de primer acceso sí permanecen implementados.

## Verificación

El entorno de trabajo no dispone de Flutter/Dart SDK, por lo que no fue posible ejecutar `flutter pub get`, `flutter analyze`, pruebas ni builds. Al abrir el proyecto en tu equipo ejecuta:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://192.168.10.135:3070/api/v1
```

Antes de producción, prueba con usuarios ROOT_ADMIN, ADMINISTRATOR, MANAGER, OPERATOR/VIEWER y un usuario sin rol. Verifica también las respuestas 403/404 en backend; la interfaz no sustituye esas validaciones.
