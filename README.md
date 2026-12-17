# HORTIGEN Flutter — aplicación móvil integrada con Auth 0.4.1

Este paquete contiene únicamente el proyecto Flutter. La API no se modifica ni se incluye en este ZIP.

## 1. Configurar la conexión con tu API local

La app admite dos espacios de rutas, de acuerdo con el registro real de Fastify en HORTIGEN Auth 0.4.1:

- Salud: `GET /health/live` y `GET /health/ready` en la raíz del servidor.
- Identity, Access y Organization: bajo `/api/v1`.

La app resuelve automáticamente esos prefijos. En Android físico, usa la IP LAN del PC donde se ejecuta la API; el teléfono y el PC deben estar en la misma red Wi-Fi y el firewall debe permitir el puerto 3070.

La dirección predeterminada de desarrollo en esta copia es `http://192.168.10.156:3070/api/v1`. Si la IP de tu PC es distinta, ejecuta con la IP real:

```powershell
flutter run --dart-define=API_BASE_URL=http://IP_DE_TU_PC:3070/api/v1
```

Para un emulador Android, usa una dirección alcanzable desde el emulador (habitualmente `10.0.2.2` para acceder al host desde el emulador estándar):

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3070/api/v1
```

El manifiesto de `debug` permite HTTP local solo durante desarrollo. Para release/producción configura HTTPS; producción rechaza una URL que no comience por `https://`.

## 2. Instalación y ejecución

Desde la carpeta `hortigen_app`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://IP_DE_TU_PC:3070/api/v1
```

Para generar un APK de prueba:

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://IP_DE_TU_PC:3070/api/v1
```

El archivo se genera en `build/app/outputs/flutter-apk/app-debug.apk`.

## 3. Navegación

- Las pantallas secundarias muestran una flecha de regreso.
- El botón Atrás de Android y el gesto de borde usan la pila de navegación de GoRouter.
- Los accesos del dashboard agregan rutas a la pila en lugar de reemplazar la pantalla anterior.
- El menú lateral se cierra como menú, sin retirar la página actual.
- Los desafíos obligatorios de cambio de contraseña y MFA siguen protegidos por las reglas de redirección; regresar no permite saltarse esos pasos.
- Las transiciones son breves y respetan la preferencia del sistema para reducir animaciones.

## 4. Explorador de endpoints

El explorador móvil contiene las 31 operaciones encontradas en los archivos de rutas de la API 0.4.1. La app utiliza el método HTTP, la sección y el espacio URL que corresponden al registro Fastify:

- Salud: `/health/...` (raíz del servidor).
- Identidad y usuarios: `/api/v1/identity/...`.
- Roles y acceso: `/api/v1/access/...`.
- Organización: `/api/v1/organization/...`.

Los parámetros dinámicos usan el formato Fastify `:userId`, `:areaId`, `:sectionId`, `:roleId` y `:assignmentId`; el explorador los presenta como campos y los sustituye antes de enviar la petición. El método y la necesidad de access token se determinan por la operación seleccionada. Los cuerpos y query params se muestran como JSON editable de ejemplo: revisa los UUID, códigos de área, permisos, tokens de desafío y demás valores antes de ejecutar.

Los permisos del JWT se muestran únicamente como referencia visual. La API conserva la autoridad sobre autenticación, autorización y alcance jerárquico.

## 5. Compatibilidad y recursos

- `minSdk = 26`: Android 8.0 (API 26) es la versión mínima objetivo de esta app; dispositivos Android modernos también quedan dentro del rango.
- Se mantienen las versiones del toolchain Android incluidas en el proyecto Flutter recibido, Java 17 y compilación Android actual.
- Las transiciones usan animaciones breves; no se agregaron motores de animación, fondos de video ni efectos pesados.
- Las listas usan desplazamiento normal y la vista de respuesta del explorador limita su vista previa para evitar desplegar cargas JSON grandes en una sola pasada.
- Se cachea la lectura inicial de permisos del formulario de alta para evitar decodificar el JWT en cada reconstrucción.

La compatibilidad de instalación no garantiza el mismo rendimiento en todos los teléfonos de 2 GB de RAM: debe validarse en el dispositivo físico, especialmente con otras apps abiertas y con respuestas API grandes.

## 6. Seguridad y límites del contrato

- Tokens nativos almacenados mediante `flutter_secure_storage`.
- La huella desbloquea localmente las credenciales y después se solicita la renovación móvil del backend.
- La sesión solo se limpia automáticamente cuando el refresh es rechazado con HTTP 401; un error de red, 404 o 500 no se presenta por sí solo como expiración.
- Las pantallas no invocan endpoints que no existen en el contrato entregado. La versión 0.4.1 no ofrece cambio de contraseña desde una sesión autenticada con contraseña actual, administración de TOTP posterior al login ni consulta de auditoría.

## 7. Alcance de validación de este paquete

Se contrastó el catálogo Flutter con los archivos de rutas Fastify suministrados: 31 operaciones, sin rutas faltantes o sobrantes, con prefijos correctos y parámetros dinámicos en formato `:param`. También se revisaron las importaciones relativas y los puntos de inyección principales.

En el entorno de generación no está instalado Flutter/Dart, por lo que no se pudo ejecutar `flutter analyze`, `flutter test` ni construir APK. Ejecuta esos comandos en tu PC antes de distribuir la app. Tampoco se ha realizado una prueba física en Android 8 con 2 GB de RAM; esa validación final requiere el dispositivo de destino.

## Referencias de plataforma

- Flutter: [plataformas Android compatibles](https://docs.flutter.dev/reference/supported-platforms).
- Android: [Android 8.0 y API level 26](https://developer.android.com/about/versions/oreo/android-8.0).
- Flutter: [gesto de retroceso predictivo de Android](https://docs.flutter.dev/platform-integration/android/predictive-back).
