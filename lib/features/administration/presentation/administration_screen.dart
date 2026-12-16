import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/di/providers.dart';
import '../../../../core/errors/app_exception.dart';
import '../data/admin_repository.dart';
class AdministrationScreen extends ConsumerStatefulWidget {
  const AdministrationScreen({super.key});

  @override
  ConsumerState<AdministrationScreen> createState() => _AdministrationScreenState();
}

class _AdministrationScreenState extends ConsumerState<AdministrationScreen> {
  ApiEndpoint _selected = apiEndpoints[10];
  final _path = TextEditingController();
  final _query = TextEditingController();
  final _body = TextEditingController();
  final _response = TextEditingController();
  String _method = 'GET';
  bool _requiresAuth = true;
  bool _loading = false;
  int? _status;
  String? _error;
  List<String> _roles = const [];
  List<String> _permissions = const [];

  @override
  void initState() {
    super.initState();
    _syncEndpoint(_selected);
    _loadClaims();
  }

  @override
  void dispose() {
    _path.dispose();
    _query.dispose();
    _body.dispose();
    _response.dispose();
    super.dispose();
  }

  void _syncEndpoint(ApiEndpoint endpoint) {
    _method = endpoint.method;
    _requiresAuth = !(
      endpoint.path.startsWith('/health/') ||
      endpoint.path == '/identity/login' ||
      endpoint.path == '/identity/password/change' ||
      endpoint.path == '/identity/mfa/totp/enrollment' ||
      endpoint.path == '/identity/mfa/totp/enrollment/verify' ||
      endpoint.path == '/identity/mfa/totp/login/verify' ||
      endpoint.path == '/identity/mfa/totp/login/verify/mobile' ||
      endpoint.path == '/identity/session/refresh' ||
      endpoint.path == '/identity/session/refresh/mobile'
    );
    _path.text = endpoint.path;
    _query.text = endpoint.queryExample ?? '';
    _body.text = endpoint.bodyExample ?? '';
  }

  Future<void> _loadClaims() async {
    final token = await ref.read(tokenStorageProvider).getAccessToken();
    if (token == null) return;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _roles = (payload['roles'] as List? ?? []).map((e) => e.toString()).toList();
        _permissions = (payload['permissions'] as List? ?? []).map((e) => e.toString()).toList();
      });
    } catch (_) {}
  }


  void _selectEndpoint(String path, {String method = 'GET'}) {
    final endpoint = apiEndpoints.firstWhere((e) => e.path == path && e.method == method);
    setState(() {
      _selected = endpoint;
      _syncEndpoint(endpoint);
      _response.clear();
      _error = null;
      _status = null;
    });
  }

  Future<void> _execute() async {
    setState(() { _loading = true; _error = null; _status = null; });
    try {
      final queryRaw = _query.text.trim().isEmpty ? null : jsonDecode(_query.text);
      final bodyRaw = _body.text.trim().isEmpty ? null : jsonDecode(_body.text);
      if (queryRaw != null && queryRaw is! Map) throw const FormatException('Los parámetros deben ser un objeto JSON.');
      if (bodyRaw != null && bodyRaw is! Map) throw const FormatException('El cuerpo debe ser un objeto JSON.');
      final result = await ref.read(adminRepositoryProvider).call(
        method: _method,
        path: _path.text.trim(),
        query: queryRaw == null ? null : Map<String, dynamic>.from(queryRaw),
        body: bodyRaw == null ? null : Map<String, dynamic>.from(bodyRaw),
        requiresAuth: _requiresAuth,
      );
      if (!mounted) return;
      setState(() { _status = result.statusCode; _response.text = const JsonEncoder.withIndent('  ').convert(result.data); });
    } catch (e) {
      if (!mounted) return;
      final detail = e is AppException
          ? 'HTTP ${e.statusCode ?? '-'} · ${e.userMessage}${e.requestId == null ? '' : '\nRequest ID: ${e.requestId}'}'
          : e.toString();
      setState(() {
        _status = e is AppException ? e.statusCode : null;
        _error = detail;
        _response.text = detail;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final modules = <(String, String)>[
      ('Usuarios', 'users.read'),
      ('Crear usuarios', 'users.create'),
      ('Editar usuarios', 'users.update'),
      ('Suspender usuarios', 'users.suspend'),
      ('Consultar roles', 'roles.read'),
      ('Crear roles', 'roles.create'),
      ('Asignar roles', 'roles.assign'),
      ('Consultar organización', 'organization.read'),
      ('Gestionar áreas y secciones', 'organization.manage'),
      ('Asignar personal', 'organization.assign'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Administración y pruebas API')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_permissions.isNotEmpty) Card(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Acceso efectivo de esta sesión', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ..._roles.map((r) => Chip(label: Text(r))),
                if (_roles.isEmpty) const Chip(label: Text('Sin rol identificado en el token')),
              ]),
              const SizedBox(height: 12),
              ...modules.map((m) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Icon(_permissions.contains(m.$2) ? Icons.check_circle : Icons.lock_outline,
                    color: _permissions.contains(m.$2) ? Colors.green : Colors.grey, size: 18),
                  const SizedBox(width: 9),
                  Expanded(child: Text(m.$1)),
                  Text(_permissions.contains(m.$2) ? 'Permitido' : 'No concedido',
                    style: TextStyle(fontSize: 12, color: _permissions.contains(m.$2) ? Colors.green : Colors.grey)),
                ]),
              )),
              const SizedBox(height: 8),
              const Text('La lista es informativa. La API valida cada permiso en el servidor y puede responder 403 o 404 según el alcance.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          )),
          const SizedBox(height: 16),
          if (_permissions.isNotEmpty) ...[
            const Text('Módulos de gestión disponibles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (_permissions.contains('users.read'))
                ActionChip(avatar: const Icon(Icons.people_outline, size: 18), label: const Text('Consultar usuarios'), onPressed: () => _selectEndpoint('/identity/users')),
              if (_permissions.contains('users.create'))
                ActionChip(avatar: const Icon(Icons.person_add_alt, size: 18), label: const Text('Crear usuario'), onPressed: () => _selectEndpoint('/identity/users', method: 'POST')),
              if (_permissions.contains('roles.read'))
                ActionChip(avatar: const Icon(Icons.badge_outlined, size: 18), label: const Text('Consultar roles'), onPressed: () => _selectEndpoint('/access/roles')),
              if (_permissions.contains('roles.create'))
                ActionChip(avatar: const Icon(Icons.add_moderator_outlined, size: 18), label: const Text('Crear rol'), onPressed: () => _selectEndpoint('/access/roles', method: 'POST')),
              if (_permissions.contains('organization.read'))
                ActionChip(avatar: const Icon(Icons.account_tree_outlined, size: 18), label: const Text('Consultar áreas'), onPressed: () => _selectEndpoint('/organization/areas')),
              if (_permissions.contains('organization.manage'))
                ActionChip(avatar: const Icon(Icons.add_business_outlined, size: 18), label: const Text('Crear área'), onPressed: () => _selectEndpoint('/organization/areas', method: 'POST')),
              if (_permissions.contains('organization.assign'))
                ActionChip(avatar: const Icon(Icons.assignment_ind_outlined, size: 18), label: const Text('Asignar personal'), onPressed: () => _selectEndpoint('/organization/users/{userId}/assignment', method: 'PUT')),
            ]),
            const SizedBox(height: 16),
          ],
          if (_permissions.isNotEmpty) Card(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Explorador funcional de endpoints', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text('Selecciona una operación, completa identificadores y datos de prueba y ejecuta la petición con el token actual. Las operaciones sensibles siguen protegidas por permisos del backend.'),
              const SizedBox(height: 14),
              DropdownButtonFormField<ApiEndpoint>(
                value: _selected,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Endpoint disponible', border: OutlineInputBorder()),
                items: apiEndpoints.map((e) => DropdownMenuItem(value: e, child: Text('${e.method}  ${e.path}', overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() { _selected = value; _syncEndpoint(value); _response.clear(); _error = null; });
                },
              ),
              const SizedBox(height: 10),
              Text(_selected.description, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _method,
                decoration: const InputDecoration(labelText: 'Método HTTP', border: OutlineInputBorder()),
                items: const ['GET','POST','PATCH','PUT','DELETE'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setState(() => _method = v ?? 'GET'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _requiresAuth,
                onChanged: (value) => setState(() => _requiresAuth = value ?? true),
                title: const Text('Enviar access token (Authorization: Bearer)'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              TextField(controller: _path, decoration: const InputDecoration(labelText: 'Ruta (relativa a /api/v1)', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _query, minLines: 2, maxLines: 5, decoration: const InputDecoration(labelText: 'Query params JSON (opcional)', hintText: '{"page":"1","pageSize":"20"}', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _body, minLines: 3, maxLines: 8, decoration: const InputDecoration(labelText: 'Body JSON (opcional)', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: ElevatedButton.icon(
                onPressed: _loading ? null : _execute,
                icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.play_arrow),
                label: Text(_loading ? 'Ejecutando...' : 'Ejecutar petición'),
              )),
              if (_error != null) Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
              if (_response.text.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: Text('Respuesta de la API${_status == null ? '' : ' · HTTP $_status'}', style: const TextStyle(fontWeight: FontWeight.bold))),
                  IconButton(tooltip: 'Copiar respuesta', onPressed: () => Clipboard.setData(ClipboardData(text: _response.text)), icon: const Icon(Icons.copy)),
                ]),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
                  child: SelectableText(_response.text, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                ),
              ],
            ]),
          )),
          if (_permissions.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Cobertura de endpoints', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('${apiEndpoints.length} operaciones disponibles: salud, autenticación, MFA, sesiones, usuarios, roles y organización.',
              style: const TextStyle(color: Colors.grey)),
          ] else
            const Card(child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Esta cuenta no tiene permisos de administración. Tu panel se limita a la información de tu propia sesión y a las funciones personales disponibles.'),
            )),
        ],
      ),
    );
  }
}
