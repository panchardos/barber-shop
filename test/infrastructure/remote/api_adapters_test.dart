import 'dart:convert';
import 'dart:typed_data';

import 'package:barber_shop/domain/entities/cliente.dart';
import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/domain/entities/servicio.dart';
import 'package:barber_shop/domain/entities/sesion_usuario.dart';
import 'package:barber_shop/domain/entities/turno.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:barber_shop/infrastructure/remote/api_auth_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_barbero_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_bloqueo_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_client.dart';
import 'package:barber_shop/infrastructure/remote/api_configuracion_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_galeria_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_pausa_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_servicio_adapter.dart';
import 'package:barber_shop/infrastructure/remote/api_turno_adapter.dart';
import 'package:barber_shop/infrastructure/remote/auth_session.dart';
import 'package:barber_shop/infrastructure/remote/auth_session_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Adaptadores remotos', () {
    late AuthSession session;
    late MemoryAuthSessionStorage storage;
    late ApiClient client;

    setUp(() {
      storage = MemoryAuthSessionStorage();
      session = AuthSession(storage: storage);
      client = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
      );
    });

    tearDown(() {
      client.close();
      session.dispose();
    });

    void activarSesion(String token) {
      session.setSession(
        token: token,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
    }

    test('el cliente agrega el token de sesión', () async {
      activarSesion('token-123');
      String? authorization;

      final mock = MockClient((request) async {
        authorization = request.headers['authorization'];
        return http.Response('{}', 200);
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );

      await api.get('/api/services');

      expect(authorization, 'Bearer token-123');
      api.close();
    });

    test('login guarda el token en la sesión', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        return http.Response(
          jsonEncode({
            'token': 'abc',
            'expiresAt': DateTime.now()
                .add(const Duration(hours: 6))
                .toUtc()
                .toIso8601String(),
            'rol': 'admin',
            'nombre': 'admin',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final auth = ApiAuthAdapter(api, session);

      await auth.login(usuario: 'admin', password: 'clave');

      expect(session.token, 'abc');
      expect(session.expiresAt, isNotNull);
      expect(storage.read()?.token, 'abc');
      expect(storage.read()?.rol, RolUsuario.admin);
      expect(auth.sesionActual?.rol, RolUsuario.admin);
      expect(auth.estaAutenticado, isTrue);
      api.close();
    });

    test('login de barbero guarda rol, barberoId y nombre', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        return http.Response(
          jsonEncode({
            'token': 'token-barbero',
            'expiresAt': DateTime.now()
                .add(const Duration(hours: 6))
                .toUtc()
                .toIso8601String(),
            'rol': 'barbero',
            'barberoId': 'BAR-2',
            'nombre': 'Barbero Dos',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final auth = ApiAuthAdapter(api, session);

      await auth.login(usuario: 'barbero2', password: 'clave');

      expect(auth.sesionActual?.rol, RolUsuario.barbero);
      expect(auth.sesionActual?.barberoId, 'BAR-2');
      expect(auth.sesionActual?.nombre, 'Barbero Dos');
      expect(storage.read()?.rol, RolUsuario.barbero);
      expect(storage.read()?.barberoId, 'BAR-2');
      api.close();
    });

    test('login inválido lanza excepción de autenticación', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'Credenciales inválidas.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final auth = ApiAuthAdapter(api, session);

      await expectLater(
        auth.login(usuario: 'admin', password: 'mal'),
        throwsA(isA<AuthenticationFailureException>()),
      );
      api.close();
    });

    test('un 401 en endpoint protegido limpia la sesión y notifica', () async {
      activarSesion('token-vencido');
      var expiraciones = 0;
      final suscripcion = session.expiraciones.listen((_) => expiraciones++);
      final mock = MockClient((request) async {
        expect(request.url.path, '/api/appointments');
        return http.Response(
          jsonEncode({'error': 'No autorizado.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );

      await expectLater(
        api.get('/api/appointments'),
        throwsA(
          isA<ApiClientException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(session.token, isNull);
      expect(session.isAuthenticated, isFalse);
      expect(storage.read(), isNull);
      expect(expiraciones, 1);

      await suscripcion.cancel();
      api.close();
    });

    test('un 401 en login no limpia la sesión ni notifica expiración', () async {
      activarSesion('token-activo');
      var expiraciones = 0;
      final suscripcion = session.expiraciones.listen((_) => expiraciones++);
      final mock = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        return http.Response(
          jsonEncode({'error': 'Credenciales inválidas.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final auth = ApiAuthAdapter(api, session);

      await expectLater(
        auth.login(usuario: 'admin', password: 'mal'),
        throwsA(isA<AuthenticationFailureException>()),
      );
      await Future<void>.delayed(Duration.zero);

      expect(session.token, 'token-activo');
      expect(storage.read()?.token, 'token-activo');
      expect(expiraciones, 0);

      await suscripcion.cancel();
      api.close();
    });

    test('logout limpia la sesión sin notificar expiración', () async {
      activarSesion('token-activo');
      var expiraciones = 0;
      final suscripcion = session.expiraciones.listen((_) => expiraciones++);
      final mock = MockClient((request) async {
        expect(request.url.path, '/api/auth/logout');
        return http.Response(
          jsonEncode({'ok': true}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final auth = ApiAuthAdapter(api, session);

      await auth.logout();
      await Future<void>.delayed(Duration.zero);

      expect(session.token, isNull);
      expect(session.expiresAt, isNull);
      expect(storage.read(), isNull);
      expect(auth.estaAutenticado, isFalse);
      expect(expiraciones, 0);

      await suscripcion.cancel();
      api.close();
    });

    test('consulta ocupados sin token para el cliente', () async {
      String? path;
      final mock = MockClient((request) async {
        path = request.url.path;
        return http.Response(
          jsonEncode([
            {'hora': '10:00', 'duracionMinutos': 30},
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiTurnoAdapter(api, session);

      final turnos = await adapter.findByDate('2030-01-15');

      expect(path, '/api/ocupados');
      expect(turnos, hasLength(1));
      expect(turnos.first.hora, '10:00');
      expect(turnos.first.servicio.duracionMinutos, 30);
      api.close();
    });

    test('consulta turnos completos con token de admin', () async {
      activarSesion('admin-token');
      String? path;
      final mock = MockClient((request) async {
        path = request.url.path;
        return http.Response(
          jsonEncode([
            {
              'id': 'TRN-1',
              'clienteNombre': 'Ana Pérez',
              'clienteTelefono': '2611234567',
              'servicioId': '1',
              'servicioNombre': 'Corte',
              'servicioDuracion': 30,
              'servicioPrecio': 5000,
              'fechaYMD': '2030-01-15',
              'hora': '10:00',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiTurnoAdapter(api, session);

      final turnos = await adapter.findByDate('2030-01-15');

      expect(path, '/api/appointments');
      expect(turnos.first.cliente.nombre, 'Ana Pérez');
      api.close();
    });

    test('reserva ocupada lanza HorarioNoDisponibleException', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'El horario no está disponible.'}),
          409,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiTurnoAdapter(api, session);
      final turno = Turno(
        id: 'TRN-1',
        cliente: Cliente(nombre: 'Ana', telefono: '2611234567'),
        servicio: Servicio(
          id: '1',
          nombre: 'Corte',
          duracionMinutos: 30,
          precio: 5000,
        ),
        fechaYMD: '2030-01-15',
        hora: '10:00',
      );

      await expectLater(
        adapter.save(turno),
        throwsA(isA<HorarioNoDisponibleException>()),
      );
      api.close();
    });

    test('parsea y envía bloqueos', () async {
      final mock = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode([
              {
                'id': 'BLQ-1',
                'fechaYMD': '2030-01-15',
                'todoElDia': false,
                'horaInicio': '10:00',
                'horaFin': '11:00',
                'motivo': 'Trámite',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 200);
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiBloqueoAdapter(api);

      final bloqueos = await adapter.findByDate('2030-01-15');
      expect(bloqueos.single.id, 'BLQ-1');
      expect(bloqueos.single.horaInicio, '10:00');
      expect(bloqueos.single.motivo, 'Trámite');

      await adapter.save(bloqueos.single);
      await adapter.delete('BLQ-1');
      api.close();
    });

    test('parsea galería, sube, reordena y elimina fotos', () async {
      activarSesion('admin-token');
      final pedidos = <String>[];
      final mock = MockClient((request) async {
        pedidos.add('${request.method} ${request.url.path}');
        if (request.method == 'GET' && request.url.path == '/api/gallery') {
          return http.Response(
            jsonEncode([
              {'id': 'GAL-1', 'contentType': 'image/png', 'orden': 0},
              {'id': 'GAL-2', 'contentType': 'image/jpeg', 'orden': 1},
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/gallery') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['contentType'], 'image/png');
          expect(body['dataBase64'], base64Encode([1, 2, 3]));
          expect(request.headers['authorization'], 'Bearer admin-token');
          return http.Response(
            jsonEncode({
              'id': 'GAL-3',
              'contentType': 'image/png',
              'orden': 2,
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/gallery/order') {
          expect(jsonDecode(request.body), {
            'ids': ['GAL-2', 'GAL-1'],
          });
          return http.Response(
            jsonEncode([]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/gallery/GAL-1') {
          return http.Response(
            jsonEncode({'ok': true}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiGaleriaAdapter(api);

      final fotos = await adapter.findAll();
      expect(fotos.map((foto) => foto.id), ['GAL-1', 'GAL-2']);
      expect(
        fotos.first.imagenUrl,
        'http://demo.test/api/gallery/GAL-1/image',
      );

      await adapter.subir(
        bytes: Uint8List.fromList([1, 2, 3]),
        contentType: 'image/png',
      );
      await adapter.reordenar(['GAL-2', 'GAL-1']);
      await adapter.eliminar('GAL-1');

      expect(pedidos, [
        'GET /api/gallery',
        'POST /api/gallery',
        'PUT /api/gallery/order',
        'DELETE /api/gallery/GAL-1',
      ]);
      api.close();
    });

    test('parsea, crea y actualiza barberos', () async {
      activarSesion('admin-token');
      final pedidos = <String>[];
      final mock = MockClient((request) async {
        pedidos.add('${request.method} ${request.url.path}');
        if (request.method == 'GET' &&
            request.url.path == '/api/barbers/active') {
          return http.Response(
            jsonEncode([
              {'id': 'BAR-1', 'nombre': 'Barbero 1'},
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'GET' && request.url.path == '/api/barbers') {
          return http.Response(
            jsonEncode([
              {
                'id': 'BAR-1',
                'nombre': 'Barbero 1',
                'usuario': 'barbero1',
                'activo': true,
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/barbers') {
          expect(jsonDecode(request.body), {
            'nombre': 'Barbero Dos',
            'usuario': 'barbero2',
            'password': 'clave',
          });
          return http.Response(
            jsonEncode({
              'id': 'BAR-2',
              'nombre': 'Barbero Dos',
              'usuario': 'barbero2',
              'activo': true,
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/barbers/BAR-2') {
          expect(jsonDecode(request.body), {
            'nombre': 'Barbero Dos',
            'usuario': 'barbero2',
            'activo': false,
            'password': 'nueva',
          });
          return http.Response(
            jsonEncode({
              'id': 'BAR-2',
              'nombre': 'Barbero Dos',
              'usuario': 'barbero2',
              'activo': false,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiBarberoAdapter(api);

      final activos = await adapter.findActivos();
      expect(activos.single.nombre, 'Barbero 1');
      expect(activos.single.activo, isTrue);

      final todos = await adapter.findAll();
      expect(todos.single.usuario, 'barbero1');

      await adapter.crear(
        nombre: 'Barbero Dos',
        usuario: 'barbero2',
        password: 'clave',
      );
      await adapter.actualizar(
        id: 'BAR-2',
        nombre: 'Barbero Dos',
        usuario: 'barbero2',
        activo: false,
        password: 'nueva',
      );

      expect(pedidos, [
        'GET /api/barbers/active',
        'GET /api/barbers',
        'POST /api/barbers',
        'PATCH /api/barbers/BAR-2',
      ]);
      api.close();
    });

    test('turnos por barbero y ocupados con barbero', () async {
      activarSesion('admin-token');
      final mock = MockClient((request) async {
        if (request.url.path == '/api/ocupados') {
          return http.Response(
            jsonEncode([
              {
                'hora': '10:00',
                'duracionMinutos': 30,
                'barberoId': 'BAR-1',
              },
              {
                'hora': '10:00',
                'duracionMinutos': 30,
                'barberoId': 'BAR-2',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/appointments') {
          expect(request.url.queryParameters['fecha'], '2030-01-15');
          expect(request.url.queryParameters['barberoId'], 'BAR-2');
          return http.Response(
            jsonEncode([
              {
                'id': 'TRN-1',
                'clienteNombre': 'Ana Pérez',
                'clienteTelefono': '2611234567',
                'servicioId': '1',
                'servicioNombre': 'Corte',
                'servicioDuracion': 30,
                'servicioPrecio': 5000,
                'fechaYMD': '2030-01-15',
                'hora': '10:00',
                'barberoId': 'BAR-2',
                'barberoNombre': 'Barbero Dos',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/appointments') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['barberoId'], 'BAR-2');
          return http.Response(
            jsonEncode({'ok': true}),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiTurnoAdapter(api, session);

      final ocupados = await adapter.findOcupadosByDate('2030-01-15');
      expect(ocupados, hasLength(2));
      expect(ocupados.map((turno) => turno.barberoId), ['BAR-1', 'BAR-2']);

      final turnos = await adapter.findByDate('2030-01-15', barberoId: 'BAR-2');
      expect(turnos.single.barberoId, 'BAR-2');
      expect(turnos.single.barberoNombre, 'Barbero Dos');

      await adapter.save(
        Turno(
          id: 'TRN-2',
          cliente: Cliente(nombre: 'Ana', telefono: '2611234567'),
          servicio: Servicio(
            id: '1',
            nombre: 'Corte',
            duracionMinutos: 30,
            precio: 5000,
          ),
          fechaYMD: '2030-01-15',
          hora: '10:00',
          barberoId: 'BAR-2',
          barberoNombre: 'Barbero Dos',
        ),
      );
      api.close();
    });

    test('parsea servicios y configuración', () async {
      final mock = MockClient((request) async {
        if (request.url.path == '/api/services') {
          return http.Response(
            jsonEncode([
              {
                'id': '1',
                'nombre': 'Corte',
                'duracionMinutos': 30,
                'precio': 5000,
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'apertura': '09:00',
            'cierre': '20:00',
            'duracionBloqueMinutos': 30,
            'diasLaborales': [1, 2, 3, 4, 5],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final servicios = await ApiServicioAdapter(api).findAll();
      final config = await ApiConfiguracionAdapter(api).getHorarioAtencion();

      expect(servicios.single.nombre, 'Corte');
      expect(config.apertura, '09:00');
      expect(config.diasLaborales, {1, 2, 3, 4, 5});
      api.close();
    });

    test('parsea y envía pausas', () async {
      final mock = MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/pausas') {
          return http.Response(
            jsonEncode([
              {
                'id': 'PAU-1',
                'tipo': 'semanal',
                'diasSemana': [1, 2, 3, 4, 5],
                'fechaInicio': null,
                'fechaFin': null,
                'todoElDia': false,
                'horaInicio': '13:00',
                'horaFin': '14:00',
                'barberoId': null,
              },
              {
                'id': 'PAU-2',
                'tipo': 'fecha',
                'diasSemana': <int>[],
                'fechaInicio': '2030-01-16',
                'fechaFin': '2030-01-16',
                'todoElDia': true,
                'horaInicio': null,
                'horaFin': null,
                'barberoId': 'BAR-2',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/pausas') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['id'], 'PAU-3');
          expect(body['tipo'], 'semanal');
          expect(body['diasSemana'], [2, 4]);
          expect(body['todoElDia'], isFalse);
          expect(body['horaInicio'], '15:00');
          expect(body['horaFin'], '16:00');
          expect(body['barberoId'], 'BAR-1');
          return http.Response(
            jsonEncode(body),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/pausas/PAU-3') {
          return http.Response(
            jsonEncode({'ok': true}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/pausas/PAU-404') {
          return http.Response(
            jsonEncode({'error': 'Pausa no encontrada.'}),
            404,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
      final api = ApiClient(
        baseUrl: Uri.parse('http://demo.test'),
        session: session,
        client: mock,
      );
      final adapter = ApiPausaAdapter(api);

      final pausas = await adapter.findAll();
      expect(pausas, hasLength(2));
      expect(pausas.first.diasSemana, {1, 2, 3, 4, 5});
      expect(pausas.first.esGeneral, isTrue);
      expect(pausas.first.tipo, TipoPausa.semanal);
      expect(pausas.first.todoElDia, isFalse);
      expect(pausas.last.barberoId, 'BAR-2');
      expect(pausas.last.tipo, TipoPausa.fecha);
      expect(pausas.last.fechaInicio, '2030-01-16');
      expect(pausas.last.todoElDia, isTrue);
      expect(pausas.last.horaInicio, isNull);

      await adapter.save(
        const Pausa(
          id: 'PAU-3',
          diasSemana: {4, 2},
          horaInicio: '15:00',
          horaFin: '16:00',
          barberoId: 'BAR-1',
        ),
      );

      await adapter.delete('PAU-3');
      await expectLater(
        adapter.delete('PAU-404'),
        throwsA(isA<PausaNotFoundException>()),
      );
      api.close();
    });
  });
}
