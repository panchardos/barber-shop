import 'dart:convert';
import 'dart:io';

import 'package:barber_shop_server/api/server_api.dart';
import 'package:barber_shop_server/auth/auth_service.dart';
import 'package:barber_shop_server/database/server_database.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

void main() {
  late ServerDatabase db;
  late HttpServer server;
  late http.Client client;
  late AuthService auth;
  late String baseUrl;
  late DateTime ahora;

  setUp(() async {
    db = await ServerDatabase.open(path: inMemoryDatabasePath);
    ahora = DateTime.utc(2026, 1, 1, 12);
    auth = AuthService(
      adminUser: 'admin',
      adminPassword: 'clave-demo',
      tokenTtl: const Duration(minutes: 5),
      now: () => ahora,
    );
    final api = ServerApi(
      db: db,
      auth: auth,
      demoResetEnabled: true,
      corsOrigin: '*',
    );
    server = await shelf_io.serve(api.handler, '127.0.0.1', 0);
    baseUrl = 'http://${server.address.host}:${server.port}';
    client = http.Client();
  });

  tearDown(() async {
    client.close();
    await server.close(force: true);
    await db.close();
  });

  Future<http.Response> get(String path, {String? token}) {
    return client.get(
      Uri.parse('$baseUrl$path'),
      headers: {if (token != null) 'authorization': 'Bearer $token'},
    );
  }

  Future<http.Response> post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) {
    return client.post(
      Uri.parse('$baseUrl$path'),
      headers: {
        'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
  }

  Future<http.Response> patch(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) {
    return client.patch(
      Uri.parse('$baseUrl$path'),
      headers: {
        'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
  }

  Future<http.Response> put(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) {
    return client.put(
      Uri.parse('$baseUrl$path'),
      headers: {
        'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
  }

  Future<http.Response> delete(String path, {String? token}) {
    return client.delete(
      Uri.parse('$baseUrl$path'),
      headers: {if (token != null) 'authorization': 'Bearer $token'},
    );
  }

  Future<String> login() async {
    final response = await post('/api/auth/login', {
      'usuario': 'admin',
      'password': 'clave-demo',
    });
    expect(response.statusCode, 200);
    return (jsonDecode(response.body) as Map<String, dynamic>)['token']
        as String;
  }

  Future<Map<String, dynamic>> crearBarbero({
    required String token,
    String nombre = 'Barbero Dos',
    String usuario = 'barbero2',
    String password = 'clave-barbero',
  }) async {
    final response = await post('/api/barbers', {
      'nombre': nombre,
      'usuario': usuario,
      'password': password,
    }, token: token);
    expect(response.statusCode, 201);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<String> loginBarbero(String usuario, String password) async {
    final response = await post('/api/auth/login', {
      'usuario': usuario,
      'password': password,
    });
    expect(response.statusCode, 200);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    expect(body['rol'], 'barbero');
    expect(body['expiresAt'], isA<String>());
    return body['token'] as String;
  }

  test('health responde correctamente', () async {
    final response = await get('/api/health');
    expect(response.statusCode, 200);
    expect(jsonDecode(response.body), {'status': 'ok'});
  });

  test('login correcto e incorrecto', () async {
    final malo = await post('/api/auth/login', {
      'usuario': 'admin',
      'password': 'incorrecta',
    });
    expect(malo.statusCode, 401);

    final token = await login();
    expect(token, isNotEmpty);
  });

  test('los endpoints de admin requieren token', () async {
    final response = await get('/api/appointments?fecha=2030-01-15');
    expect(response.statusCode, 401);
  });

  test('los endpoints de admin rechazan un token vencido', () async {
    final token = await login();
    final vigente = await get(
      '/api/appointments?fecha=2030-01-15',
      token: token,
    );
    expect(vigente.statusCode, 200);

    ahora = ahora.add(const Duration(minutes: 6));

    final vencido = await get(
      '/api/appointments?fecha=2030-01-15',
      token: token,
    );
    expect(vencido.statusCode, 401);
  });

  test('servicios y configuración públicos', () async {
    final services = await get('/api/services');
    expect(services.statusCode, 200);
    final servicesJson = jsonDecode(services.body) as List<dynamic>;
    expect(servicesJson, hasLength(4));

    final config = await get('/api/config');
    expect(config.statusCode, 200);
    final configJson = jsonDecode(config.body) as Map<String, dynamic>;
    expect(configJson['apertura'], '09:00');
  });

  test('galería: sube, lista, sirve imagen, reordena y elimina', () async {
    final png = <int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      1,
      2,
      3,
    ];
    final jpeg = <int>[0xFF, 0xD8, 0xFF, 0xE0, 4, 5, 6];

    final sinToken = await post('/api/gallery', {
      'contentType': 'image/png',
      'dataBase64': base64Encode(png),
    });
    expect(sinToken.statusCode, 401);

    final token = await login();

    final subida1 = await post('/api/gallery', {
      'contentType': 'image/png',
      'dataBase64': base64Encode(png),
    }, token: token);
    expect(subida1.statusCode, 201);
    final id1 =
        (jsonDecode(subida1.body) as Map<String, dynamic>)['id'] as String;

    final subida2 = await post('/api/gallery', {
      'contentType': 'image/jpeg',
      'dataBase64': base64Encode(jpeg),
    }, token: token);
    expect(subida2.statusCode, 201);
    final id2 =
        (jsonDecode(subida2.body) as Map<String, dynamic>)['id'] as String;

    final lista = await get('/api/gallery');
    expect(lista.statusCode, 200);
    final listaJson = jsonDecode(lista.body) as List<dynamic>;
    expect(
      listaJson.map((item) => (item as Map<String, dynamic>)['id']),
      [id1, id2],
    );

    final imagen = await get('/api/gallery/$id1/image');
    expect(imagen.statusCode, 200);
    expect(imagen.headers['content-type'], 'image/png');
    expect(imagen.bodyBytes, png);

    final reordenSinToken = await put('/api/gallery/order', {
      'ids': [id2, id1],
    });
    expect(reordenSinToken.statusCode, 401);

    final reorden = await put('/api/gallery/order', {
      'ids': [id2, id1],
    }, token: token);
    expect(reorden.statusCode, 200);
    final reordenJson = jsonDecode(reorden.body) as List<dynamic>;
    expect(
      reordenJson.map((item) => (item as Map<String, dynamic>)['id']),
      [id2, id1],
    );

    final borrarSinToken = await delete('/api/gallery/$id1');
    expect(borrarSinToken.statusCode, 401);

    final borrar = await delete('/api/gallery/$id1', token: token);
    expect(borrar.statusCode, 200);

    final imagenEliminada = await get('/api/gallery/$id1/image');
    expect(imagenEliminada.statusCode, 404);

    final listaFinal = await get('/api/gallery');
    expect(jsonDecode(listaFinal.body), hasLength(1));
  });

  test('galería: valida formato, contenido y límite de fotos', () async {
    final token = await login();

    final formato = await post('/api/gallery', {
      'contentType': 'image/gif',
      'dataBase64': base64Encode([1, 2, 3]),
    }, token: token);
    expect(formato.statusCode, 400);

    final firma = await post('/api/gallery', {
      'contentType': 'image/png',
      'dataBase64': base64Encode([1, 2, 3]),
    }, token: token);
    expect(firma.statusCode, 400);

    final png = base64Encode([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      1,
    ]);
    for (var i = 0; i < 12; i++) {
      final response = await post('/api/gallery', {
        'contentType': 'image/png',
        'dataBase64': png,
      }, token: token);
      expect(response.statusCode, 201);
    }

    final excedido = await post('/api/gallery', {
      'contentType': 'image/png',
      'dataBase64': png,
    }, token: token);
    expect(excedido.statusCode, 400);
  });

  test('barberos: alta, edición, desactivación y login con rol', () async {
    final token = await login();

    final activosInicial = await get('/api/barbers/active');
    expect(activosInicial.statusCode, 200);
    final activosInicialJson =
        jsonDecode(activosInicial.body) as List<dynamic>;
    expect(activosInicialJson, hasLength(1));
    expect(activosInicialJson.first['id'], 'BAR-1');

    final sinToken = await get('/api/barbers');
    expect(sinToken.statusCode, 401);

    final adminList = await get('/api/barbers', token: token);
    expect(adminList.statusCode, 200);
    final adminListJson = jsonDecode(adminList.body) as List<dynamic>;
    expect(adminListJson, hasLength(1));
    expect(adminListJson.first.containsKey('password_hash'), isFalse);

    final creado = await crearBarbero(token: token);
    final barberoId = creado['id'] as String;
    expect(creado['activo'], isTrue);

    final duplicado = await post('/api/barbers', {
      'nombre': 'Otro',
      'usuario': 'BARBERO2',
      'password': 'otra',
    }, token: token);
    expect(duplicado.statusCode, 409);

    final loginResponse = await post('/api/auth/login', {
      'usuario': 'barbero2',
      'password': 'clave-barbero',
    });
    expect(loginResponse.statusCode, 200);
    final loginJson = jsonDecode(loginResponse.body) as Map<String, dynamic>;
    expect(loginJson['rol'], 'barbero');
    expect(loginJson['barberoId'], barberoId);
    expect(loginJson['nombre'], 'Barbero Dos');

    final barberToken = loginJson['token'] as String;

    final activos = await get('/api/barbers/active');
    final activosJson = jsonDecode(activos.body) as List<dynamic>;
    expect(activosJson, hasLength(2));

    // Un barbero solo puede acceder a su agenda.
    final crearServicio = await post('/api/services', {
      'nombre': 'No permitido',
      'duracionMinutos': 30,
      'precio': 1000,
    }, token: barberToken);
    expect(crearServicio.statusCode, 403);

    final actualizarConfig = await put('/api/config', {
      'apertura': '09:00',
      'cierre': '18:00',
      'duracionBloqueMinutos': 30,
    }, token: barberToken);
    expect(actualizarConfig.statusCode, 403);

    final crearBloqueo = await post('/api/bloqueos', {
      'fechaYMD': '2030-01-15',
      'todoElDia': true,
    }, token: barberToken);
    expect(crearBloqueo.statusCode, 403);

    final listarBarberos = await get('/api/barbers', token: barberToken);
    expect(listarBarberos.statusCode, 403);

    final reset = await post('/api/demo/reset', {}, token: barberToken);
    expect(reset.statusCode, 403);

    final galeria = await post('/api/gallery', {
      'contentType': 'image/png',
      'dataBase64': base64Encode([1, 2, 3]),
    }, token: barberToken);
    expect(galeria.statusCode, 403);

    final historial = await get(
      '/api/appointments?telefono=2611234567',
      token: barberToken,
    );
    expect(historial.statusCode, 403);

    final agenda = await get(
      '/api/appointments?fecha=2030-01-15',
      token: barberToken,
    );
    expect(agenda.statusCode, 200);

    final desactivado = await patch('/api/barbers/$barberoId', {
      'activo': false,
    }, token: token);
    expect(desactivado.statusCode, 200);
    expect(
      (jsonDecode(desactivado.body) as Map<String, dynamic>)['activo'],
      isFalse,
    );

    final loginDesactivado = await post('/api/auth/login', {
      'usuario': 'barbero2',
      'password': 'clave-barbero',
    });
    expect(loginDesactivado.statusCode, 401);

    final agendaConTokenViejo = await get(
      '/api/appointments?fecha=2030-01-15',
      token: barberToken,
    );
    expect(agendaConTokenViejo.statusCode, 401);
  });

  test('agendas paralelas: mismo horario con distinto barbero', () async {
    final token = await login();
    final barbero2 = await crearBarbero(token: token);
    final barbero2Id = barbero2['id'] as String;
    final barberToken = await loginBarbero('barbero2', 'clave-barbero');

    const fecha = '2030-02-10';
    Map<String, dynamic> turnoBody(String id) => {
      'id': id,
      'clienteNombre': 'Cliente $id',
      'clienteTelefono': '2611234567',
      'servicioId': '1',
      'fechaYMD': fecha,
      'hora': '10:00',
    };

    final primero = await post('/api/appointments', turnoBody('TRN-PAR-1'));
    expect(primero.statusCode, 201);
    final primeroJson = jsonDecode(primero.body) as Map<String, dynamic>;
    expect(primeroJson['barberoId'], 'BAR-1');

    final segundo = await post('/api/appointments', turnoBody('TRN-PAR-2'));
    expect(segundo.statusCode, 201);
    final segundoJson = jsonDecode(segundo.body) as Map<String, dynamic>;
    expect(segundoJson['barberoId'], barbero2Id);

    final repetido = await post('/api/appointments', {
      ...turnoBody('TRN-PAR-3'),
      'barberoId': 'BAR-1',
    });
    expect(repetido.statusCode, 409);

    final ocupados = await get('/api/ocupados?fecha=$fecha');
    final ocupadosJson = jsonDecode(ocupados.body) as List<dynamic>;
    expect(ocupadosJson, hasLength(2));

    final ocupadosBarbero2 = await get(
      '/api/ocupados?fecha=$fecha&barberoId=$barbero2Id',
    );
    final ocupadosBarbero2Json =
        jsonDecode(ocupadosBarbero2.body) as List<dynamic>;
    expect(ocupadosBarbero2Json, hasLength(1));
    expect(ocupadosBarbero2Json.first['barberoId'], barbero2Id);

    final agendaAdmin = await get(
      '/api/appointments?fecha=$fecha&barberoId=$barbero2Id',
      token: token,
    );
    final agendaAdminJson = jsonDecode(agendaAdmin.body) as List<dynamic>;
    expect(agendaAdminJson, hasLength(1));
    expect(agendaAdminJson.first['barberoNombre'], 'Barbero Dos');

    final agendaBarbero = await get(
      '/api/appointments?fecha=$fecha',
      token: barberToken,
    );
    final agendaBarberoJson = jsonDecode(agendaBarbero.body) as List<dynamic>;
    expect(agendaBarberoJson, hasLength(1));
    expect(agendaBarberoJson.first['id'], 'TRN-PAR-2');

    final cancelarAjeno = await delete(
      '/api/appointments/TRN-PAR-1',
      token: barberToken,
    );
    expect(cancelarAjeno.statusCode, 403);

    final crearParaOtro = await post('/api/appointments', {
      ...turnoBody('TRN-PAR-4'),
      'hora': '11:00',
      'barberoId': 'BAR-1',
    }, token: barberToken);
    expect(crearParaOtro.statusCode, 403);

    final crearPropio = await post('/api/appointments', {
      ...turnoBody('TRN-PAR-5'),
      'hora': '11:00',
    }, token: barberToken);
    expect(crearPropio.statusCode, 201);
    final crearPropioJson = jsonDecode(crearPropio.body) as Map<String, dynamic>;
    expect(crearPropioJson['barberoId'], barbero2Id);

    final cancelarPropio = await delete(
      '/api/appointments/TRN-PAR-5',
      token: barberToken,
    );
    expect(cancelarPropio.statusCode, 200);
  });

  test('reserva, conflicto, consulta y cancelación', () async {
    final token = await login();

    const fecha = '2030-01-15';
    final body = {
      'id': 'TRN-TEST-1',
      'clienteNombre': 'Ana Pérez',
      'clienteTelefono': '2611234567',
      'servicioId': '1',
      'fechaYMD': fecha,
      'hora': '10:00',
    };

    final created = await post('/api/appointments', body);
    expect(created.statusCode, 201);

    final repeated = await post('/api/appointments', {
      ...body,
      'id': 'TRN-TEST-2',
    });
    expect(repeated.statusCode, 409);

    final occupied = await get('/api/ocupados?fecha=$fecha');
    expect(occupied.statusCode, 200);
    final occupiedJson = jsonDecode(occupied.body) as List<dynamic>;
    expect(occupiedJson, hasLength(1));
    expect(occupiedJson.first['hora'], '10:00');
    expect(occupiedJson.first.containsKey('clienteNombre'), isFalse);

    final agenda = await get('/api/appointments?fecha=$fecha', token: token);
    expect(agenda.statusCode, 200);
    final agendaJson = jsonDecode(agenda.body) as List<dynamic>;
    expect(agendaJson, hasLength(1));
    expect(agendaJson.first['clienteNombre'], 'Ana Pérez');

    final history = await get(
      '/api/appointments?telefono=2611234567',
      token: token,
    );
    expect(history.statusCode, 200);
    expect(jsonDecode(history.body), hasLength(1));

    final canceled = await delete('/api/appointments/TRN-TEST-1', token: token);
    expect(canceled.statusCode, 200);

    final occupiedAfter = await get('/api/ocupados?fecha=$fecha');
    expect(jsonDecode(occupiedAfter.body), isEmpty);

    final historyAfter = await get(
      '/api/appointments?telefono=2611234567',
      token: token,
    );
    final historyAfterJson = jsonDecode(historyAfter.body) as List<dynamic>;
    expect(historyAfterJson, hasLength(1));
    expect(historyAfterJson.first['estado'], 'cancelado');
  });

  test('crear y actualizar servicio', () async {
    final token = await login();

    final created = await post('/api/services', {
      'id': '10',
      'nombre': 'Coloración',
      'duracionMinutos': 60,
      'precio': 12000,
    }, token: token);
    expect(created.statusCode, 201);

    final services = await get('/api/services');
    expect(jsonDecode(services.body), hasLength(5));

    final updated = await patch('/api/services/10/price', {
      'precio': 15000,
    }, token: token);
    expect(updated.statusCode, 200);
    expect((jsonDecode(updated.body) as Map<String, dynamic>)['precio'], 15000);

    final unauthorized = await post('/api/services', {
      'id': '11',
      'nombre': 'Otro',
      'duracionMinutos': 30,
      'precio': 1000,
    });
    expect(unauthorized.statusCode, 401);
  });

  test('actualizar configuración', () async {
    final token = await login();

    final updated = await put('/api/config', {
      'apertura': '10:00',
      'cierre': '18:00',
      'duracionBloqueMinutos': 45,
      'pausaInicio': '13:00',
      'pausaFin': '14:00',
      'diasLaborales': [1, 2, 3, 4, 5],
    }, token: token);
    expect(updated.statusCode, 200);

    final config = await get('/api/config');
    final json = jsonDecode(config.body) as Map<String, dynamic>;
    expect(json['apertura'], '10:00');
    expect(json['duracionBloqueMinutos'], 45);
    expect(json['pausaInicio'], '13:00');
    expect(json['pausaFin'], '14:00');
    expect(json['diasLaborales'], [1, 2, 3, 4, 5]);
  });

  test('bloqueos: crear, listar, bloquear reserva y eliminar', () async {
    final token = await login();

    final unauthorized = await post('/api/bloqueos', {
      'fechaYMD': '2030-01-15',
      'todoElDia': true,
    });
    expect(unauthorized.statusCode, 401);

    final created = await post('/api/bloqueos', {
      'id': 'BLQ-TEST',
      'fechaYMD': '2030-01-15',
      'todoElDia': false,
      'horaInicio': '10:00',
      'horaFin': '11:00',
      'motivo': 'Trámite',
    }, token: token);
    expect(created.statusCode, 201);

    final bloqueos = await get('/api/bloqueos?fecha=2030-01-15');
    expect(bloqueos.statusCode, 200);
    final bloqueosJson = jsonDecode(bloqueos.body) as List<dynamic>;
    expect(bloqueosJson, hasLength(1));
    expect(bloqueosJson.first['motivo'], 'Trámite');

    final appointment = await post('/api/appointments', {
      'id': 'TRN-BLOQUEADO',
      'clienteNombre': 'Ana Pérez',
      'clienteTelefono': '2611234567',
      'servicioId': '1',
      'fechaYMD': '2030-01-15',
      'hora': '10:00',
    });
    expect(appointment.statusCode, 409);

    final deleted = await delete('/api/bloqueos/BLQ-TEST', token: token);
    expect(deleted.statusCode, 200);

    final bloqueosDespues = await get('/api/bloqueos?fecha=2030-01-15');
    expect(jsonDecode(bloqueosDespues.body), isEmpty);
  });

  test('reset de demo protegido', () async {
    final token = await login();

    final subida = await post('/api/gallery', {
      'contentType': 'image/png',
      'dataBase64': base64Encode([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        1,
      ]),
    }, token: token);
    expect(subida.statusCode, 201);

    final unauthorized = await post('/api/demo/reset', {});
    expect(unauthorized.statusCode, 401);

    final reset = await post('/api/demo/reset', {}, token: token);
    expect(reset.statusCode, 200);

    final services = await get('/api/services');
    expect(jsonDecode(services.body), hasLength(4));

    final galeria = await get('/api/gallery');
    expect(jsonDecode(galeria.body), isEmpty);
  });
}
