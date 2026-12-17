import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_config.dart';
import '../../../app/di/providers.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/api_route_resolver.dart';
import '../data/admin_repository.dart';

class AdministrationScreen extends ConsumerStatefulWidget {
  const AdministrationScreen({super.key});

  @override
  ConsumerState<AdministrationScreen> createState() =>
      _AdministrationScreenState();
}

class _AdministrationScreenState extends ConsumerState<AdministrationScreen> {
  late ApiEndpoint _selected;
  late String _selectedSection;

  final _query = TextEditingController();
  final _body = TextEditingController();
  final _response = TextEditingController();
  final Map<String, TextEditingController> _pathParameters = {};

  bool _loading = false;
  int? _status;
  String? _error;
  String? _lastRequestPath;
  List<String> _roles = const [];
  List<String> _permissions = const [];

  bool get _isWeb => AppConfig.isWebClient;

  List<ApiEndpoint> get _platformEndpoints => apiEndpoints
      .where((endpoint) => switch (endpoint.platform) {
            ApiEndpointPlatform.all => true,
            ApiEndpointPlatform.web => _isWeb,
            ApiEndpointPlatform.native => !_isWeb,
          })
      .toList(growable: false);

  List<String> get _sections => _platformEndpoints
      .map((endpoint) => endpoint.section)
      .toSet()
      .toList(growable: false);

  List<ApiEndpoint> get _sectionEndpoints => _platformEndpoints
      .where((endpoint) => endpoint.section == _selectedSection)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _selected = apiEndpoints.first;
    _selectedSection = _selected.section;
    _syncEndpoint(_selected);
    _loadClaims();
  }

  @override
  void dispose() {
    _query.dispose();
    _body.dispose();
    _response.dispose();
    for (final controller in _pathParameters.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncEndpoint(ApiEndpoint endpoint) {
    for (final controller in _pathParameters.values) {
      controller.dispose();
    }
    _pathParameters
      ..clear()
      ..addEntries(
        endpoint.pathParameters.map(
          (name) => MapEntry(name, TextEditingController()),
        ),
      );

    _selectedSection = endpoint.section;
    _query.text = endpoint.queryExample ?? '';
    _body.text = endpoint.bodyExample ?? '';
  }

  Future<void> _loadClaims() async {
    try {
      final token = await ref.read(tokenStorageProvider).getAccessToken();
      if (token == null || token.isEmpty) return;

      final parts = token.split('.');
      if (parts.length != 3) return;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;

      if (!mounted) return;
      setState(() {
        _roles = (payload['roles'] as List? ?? [])
            .map((value) => value.toString())
            .toList(growable: false);
        _permissions = (payload['permissions'] as List? ?? [])
            .map((value) => value.toString())
            .toList(growable: false);
      });
    } catch (_) {
      // El servidor continúa siendo la autoridad de autorización.
    }
  }

  void _selectEndpoint(ApiEndpoint endpoint) {
    setState(() {
      _selected = endpoint;
      _syncEndpoint(endpoint);
      _response.clear();
      _error = null;
      _status = null;
      _lastRequestPath = null;
    });
  }

  String _resolvedEndpointPath({bool allowEmptyParameters = false}) {
    var path = _selected.path;
    for (final name in _selected.pathParameters) {
      final value = _pathParameters[name]?.text.trim() ?? '';
      if (value.isEmpty) {
        if (allowEmptyParameters) continue;
        throw FormatException('Completa el parámetro de ruta "$name".');
      }
      path = path.replaceAll(':$name', Uri.encodeComponent(value));
    }
    return path;
  }

  String _requestUrlPreview(AppConfig config) {
    final path = _resolvedEndpointPath(allowEmptyParameters: true);
    final requestPath = ApiRouteResolver.resolve(path);
    return '${config.apiOrigin}$requestPath';
  }

  Map<String, dynamic>? _decodeJsonObject(
    String source,
    String fieldName,
  ) {
    if (source.trim().isEmpty) return null;
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw FormatException('$fieldName debe ser un objeto JSON.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  String _formatResponse(dynamic data) {
    final formatted = const JsonEncoder.withIndent('  ').convert(data);
    const maxPreviewCharacters = 60000;
    if (formatted.length <= maxPreviewCharacters) return formatted;
    return '${formatted.substring(0, maxPreviewCharacters)}\n\n'
        '… Vista previa recortada (${formatted.length} caracteres en total).';
  }

  Future<void> _execute() async {
    if (_loading) return;

    String resolvedPath;
    Map<String, dynamic>? query;
    Map<String, dynamic>? body;

    try {
      resolvedPath = _resolvedEndpointPath();
      query = _decodeJsonObject(_query.text, 'Query params');
      body = _decodeJsonObject(_body.text, 'Body');
    } on FormatException catch (error) {
      setState(() {
        _error = error.message;
        _status = null;
      });
      return;
    } catch (error) {
      setState(() {
        _error = error.toString();
        _status = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _status = null;
      _lastRequestPath = ApiRouteResolver.resolve(resolvedPath);
      _response.clear();
    });

    try {
      final result = await ref.read(adminRepositoryProvider).call(
            method: _selected.method,
            path: resolvedPath,
            query: query,
            body: body,
            requiresAuth: _selected.requiresAuth,
          );

      if (!mounted) return;
      setState(() {
        _status = result.statusCode;
        _response.text = _formatResponse(result.data);
      });
    } catch (error) {
      if (!mounted) return;
      final detail = error is AppException
          ? 'HTTP ${error.statusCode ?? '-'} · ${error.userMessage}'
              '${error.requestId == null ? '' : '\nRequest ID: ${error.requestId}'}'
          : error.toString();
      setState(() {
        _status = error is AppException ? error.statusCode : null;
        _error = detail;
        _response.text = detail;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copyResponse() async {
    if (_response.text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _response.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Respuesta copiada.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.dashboard);
    }
  }

  Color _methodColor(String method, ColorScheme colors) => switch (method) {
        'GET' => colors.primary,
        'POST' => const Color(0xFF176B45),
        'PATCH' => const Color(0xFF8A5A00),
        'PUT' => const Color(0xFF315D9B),
        'DELETE' => colors.error,
        _ => colors.onSurfaceVariant,
      };

  Widget _methodTag(String method) {
    final color = _methodColor(method, Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        method,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildClaimsCard() {
    final modulePermissions = <(String, String)>[
      ('Consultar usuarios', 'users.read'),
      ('Crear usuarios', 'users.create'),
      ('Editar usuarios', 'users.update'),
      ('Suspender usuarios', 'users.suspend'),
      ('Consultar roles', 'roles.read'),
      ('Crear roles', 'roles.create'),
      ('Asignar roles', 'roles.assign'),
      ('Revocar roles', 'roles.revoke'),
      ('Consultar organización', 'organization.read'),
      ('Gestionar áreas y secciones', 'organization.manage'),
      ('Asignar personal', 'organization.assign'),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.admin_panel_settings_outlined),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Acceso de esta sesión',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${_permissions.length} permisos',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _roles.isEmpty
                  ? const [Chip(label: Text('Sin rol identificado'))]
                  : _roles.map((role) => Chip(label: Text(role))).toList(),
            ),
            const SizedBox(height: 12),
            ...modulePermissions.map((entry) {
              final granted = _permissions.contains(entry.$2);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      granted ? Icons.check_circle_rounded : Icons.lock_outline,
                      size: 18,
                      color: granted ? AppColors.success : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 9),
                    Expanded(child: Text(entry.$1)),
                    Text(
                      granted ? 'En token' : 'No concedido',
                      style: TextStyle(
                        fontSize: 12,
                        color: granted ? AppColors.success : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            const Text(
              'Esta lectura del JWT es orientativa. La autorización efectiva y el alcance jerárquico se validan siempre en la API.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestEditor(AppConfig config) {
    final selectedParameters = _selected.pathParameters;
    final permission = _selected.permission;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.tune_rounded),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Configurar petición',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _loading ? null : () => _selectEndpoint(_selected),
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('Restablecer'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('section-$_selectedSection'),
              initialValue: _selectedSection,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Sección de la API',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
              items: _sections
                  .map((section) => DropdownMenuItem(
                        value: section,
                        child: Text(section, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(growable: false),
              onChanged: _loading
                  ? null
                  : (section) {
                      if (section == null) return;
                      final firstEndpoint = _platformEndpoints.firstWhere(
                        (endpoint) => endpoint.section == section,
                      );
                      _selectEndpoint(firstEndpoint);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ApiEndpoint>(
              key: ValueKey<String>(
                'endpoint-${_selected.method}-${_selected.path}',
              ),
              initialValue: _selected,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Operación disponible',
                prefixIcon: Icon(Icons.api_outlined),
              ),
              items: _sectionEndpoints
                  .map((endpoint) => DropdownMenuItem<ApiEndpoint>(
                        value: endpoint,
                        child: Row(
                          children: [
                            _methodTag(endpoint.method),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                endpoint.path,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(growable: false),
              onChanged: _loading
                  ? null
                  : (endpoint) {
                      if (endpoint != null) _selectEndpoint(endpoint);
                    },
            ),
            const SizedBox(height: 10),
            Text(
              _selected.description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _methodTag(_selected.method),
                Chip(
                  avatar: Icon(
                    _selected.requiresAuth ? Icons.lock_outline : Icons.public,
                    size: 16,
                  ),
                  label: Text(
                    _selected.requiresAuth ? 'Requiere access token' : 'Sin Bearer token',
                  ),
                ),
                if (permission != null)
                  Chip(
                    avatar: Icon(
                      _permissions.contains(permission)
                          ? Icons.verified_user_outlined
                          : Icons.info_outline,
                      size: 16,
                    ),
                    label: Text('Permiso: $permission'),
                  ),
              ],
            ),
            if (selectedParameters.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text(
                'Parámetros de ruta',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              ...selectedParameters.map((name) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: TextField(
                      controller: _pathParameters[name],
                      enabled: !_loading,
                      decoration: InputDecoration(
                        labelText: name,
                        hintText: _selected.pathParameterHints[name] ?? 'Valor requerido',
                        prefixIcon: const Icon(Icons.tag),
                      ),
                      onChanged: (_) {
                        // Refresh the resolved URL as path values are typed.
                        setState(() {});
                      },
                    ),
                  )),
            ],
            const SizedBox(height: 8),
            const Text(
              'URL que se enviará',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                _requestUrlPreview(config),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _query,
              enabled: !_loading,
              minLines: 2,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Query params · JSON',
                hintText: '{"page":"1","pageSize":"20"}',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.filter_alt_outlined),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _body,
              enabled: !_loading,
              minLines: 3,
              maxLines: 7,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Body · JSON',
                hintText: '{\n  "campo": "valor"\n}',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.data_object),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _loading ? null : _execute,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: Text(_loading ? 'Enviando petición…' : 'Ejecutar endpoint'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponseCard() {
    if (_response.text.isEmpty) return const SizedBox.shrink();

    final isSuccess = _status != null && _status! >= 200 && _status! < 300;
    final statusText = _status == null ? 'Sin código HTTP' : 'HTTP $_status';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Card(
        key: ValueKey<String>('${_status ?? 'error'}-${_response.text.hashCode}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.output_rounded),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Respuesta del servidor',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: (isSuccess ? AppColors.success : AppColors.error)
                          .withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: isSuccess ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copiar respuesta',
                    onPressed: _copyResponse,
                    icon: const Icon(Icons.copy_outlined),
                  ),
                ],
              ),
              if (_lastRequestPath != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${_selected.method} $_lastRequestPath',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 9),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(maxHeight: 360),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _response.text,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Regresar',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _goBack,
        ),
        title: const Text('Administración API'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(
                          Icons.hub_outlined,
                          size: 34,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Explorador de HORTIGEN Auth',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_platformEndpoints.length} operaciones disponibles · ${_sections.length} secciones',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (_permissions.isNotEmpty) _buildClaimsCard(),
                if (_permissions.isNotEmpty) const SizedBox(height: 14),
                _buildRequestEditor(config),
                const SizedBox(height: 14),
                _buildResponseCard(),
                const SizedBox(height: 12),
                const Text(
                  'Los marcadores de ruta se solicitan como campos separados y se sustituyen en el formato que usa Fastify (:param). Los prefijos de URL se resuelven automáticamente: salud en raíz y módulos bajo /api/v1.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
