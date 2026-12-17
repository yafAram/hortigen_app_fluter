import 'package:flutter_test/flutter_test.dart';
import 'package:hortigen_app/core/network/api_route_resolver.dart';
import 'package:hortigen_app/features/administration/data/admin_repository.dart';

void main() {
  group('ApiRouteResolver', () {
    test('keeps health routes at the server root', () {
      expect(ApiRouteResolver.resolve('/health/live'), '/health/live');
      expect(ApiRouteResolver.resolve('/health/ready'), '/health/ready');
    });

    test('adds the API version to module routes', () {
      expect(
        ApiRouteResolver.resolve('/identity/login'),
        '/api/v1/identity/login',
      );
      expect(
        ApiRouteResolver.resolve('/access/roles'),
        '/api/v1/access/roles',
      );
      expect(
        ApiRouteResolver.resolve('/organization/areas'),
        '/api/v1/organization/areas',
      );
    });

    test('does not duplicate an existing API prefix', () {
      expect(
        ApiRouteResolver.resolve('/api/v1/identity/login'),
        '/api/v1/identity/login',
      );
    });

    test('rejects full URLs and empty paths', () {
      expect(
        () => ApiRouteResolver.resolve('https://api.example.com/login'),
        throwsArgumentError,
      );
      expect(() => ApiRouteResolver.resolve(' '), throwsArgumentError);
    });
  });

  group('HORTIGEN Auth 0.4.1 endpoint catalog', () {
    test('contains all 31 registered operations', () {
      expect(apiEndpoints, hasLength(31));
    });

    test('uses Fastify :parameter templates, not brace placeholders', () {
      expect(
        apiEndpoints.where(
          (endpoint) => endpoint.path.contains('{') || endpoint.path.contains('}'),
        ),
        isEmpty,
      );
    });

    test('maps each endpoint to the correct URL space', () {
      for (final endpoint in apiEndpoints) {
        final resolved = ApiRouteResolver.resolve(endpoint.path);
        if (endpoint.path.startsWith('/health/')) {
          expect(resolved, endpoint.path);
        } else {
          expect(resolved, startsWith('/api/v1/'));
        }
      }
    });

    test('uses only supported HTTP methods', () {
      const methods = {'GET', 'POST', 'PUT', 'PATCH', 'DELETE'};
      expect(
        apiEndpoints.every((endpoint) => methods.contains(endpoint.method)),
        isTrue,
      );
    });
  });
}
