import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../auth/auth_service.dart';
import '../auth/password_hasher.dart';
import '../database/server_database.dart';
import '../domain/server_availability.dart';
import '../gallery/gallery_image_types.dart';
import '../gallery/gallery_limits.dart';
import 'api_exception.dart';
import 'json_helpers.dart';

class ServerApi {
  final ServerDatabase db;
  final AuthService auth;
  final bool demoResetEnabled;
  final String corsOrigin;

  ServerApi({
    required this.db,
    required this.auth,
    required this.demoResetEnabled,
    required this.corsOrigin,
  });

  Handler get handler {
    final router = Router();

    router.get('/api/health', (Request request) {
      return jsonResponse({'status': 'ok'});
    });

    router.post('/api/auth/login', _login);
    router.post('/api/auth/logout', _logout);

    router.get('/api/services', _listServices);
    router.get('/api/config', _getConfig);
    router.get('/api/ocupados', _occupied);
    router.get('/api/bloqueos', _listBloqueos);
    router.get('/api/pausas', _listPausas);
    router.get('/api/barbers/active', _listActiveBarbers);
    router.get('/api/gallery', _listGallery);
    router.get('/api/gallery/<id>/image', _galleryImage);
    router.post('/api/appointments', _createAppointment);

    router.post('/api/bloqueos', _createBloqueo);
    router.delete('/api/bloqueos/<id>', _deleteBloqueo);
    router.post('/api/pausas', _createPausa);
    router.delete('/api/pausas/<id>', _deletePausa);

    router.get('/api/appointments', _listAppointments);
    router.delete('/api/appointments/<id>', _cancelAppointment);

    router.get('/api/barbers', _listBarbers);
    router.post('/api/barbers', _createBarber);
    router.patch('/api/barbers/<id>', _updateBarber);

    router.post('/api/gallery', _uploadGalleryPhoto);
    router.put('/api/gallery/order', _reorderGallery);
    router.delete('/api/gallery/<id>', _deleteGalleryPhoto);

    router.post('/api/services', _createService);
    router.patch('/api/services/<id>/price', _updatePrice);
    router.put('/api/config', _updateConfig);
    router.post('/api/demo/reset', _resetDemo);

    return Pipeline()
        .addMiddleware(_cors())
        .addMiddleware(_errors())
        .addHandler(router.call);
  }

  Future<(Response?, AuthTokenInfo?)> _autenticar(
    Request request, {
    bool soloAdmin = false,
  }) async {
    final info = auth.validateToken(bearerToken(request));
    if (info == null) {
      return (errorResponse(401, 'No autorizado.'), null);
    }

    if (info.esBarbero) {
      final barberoId = info.barberId;
      final barbero = barberoId == null ? null : await db.findBarber(barberoId);
      if (barbero == null || (barbero['activo'] as int? ?? 0) != 1) {
        return (errorResponse(401, 'No autorizado.'), null);
      }
    }

    if (soloAdmin && !info.esAdmin) {
      return (errorResponse(403, 'No tenés permisos suficientes.'), null);
    }

    return (null, info);
  }

  Future<Response> _login(Request request) async {
    final body = await readJson(request);
    final usuario = _requiredString(body, 'usuario');
    final password = _requiredString(body, 'password');

    final adminToken = auth.login(usuario, password);
    if (adminToken != null) {
      return _sessionResponse(auth.validateToken(adminToken)!, nombre: usuario);
    }

    final barbero = await db.findBarberByUsuario(usuario);
    if (barbero != null &&
        (barbero['activo'] as int? ?? 0) == 1 &&
        PasswordHasher.verifyPassword(
          password: password,
          hash: barbero['password_hash'] as String? ?? '',
          salt: barbero['password_salt'] as String? ?? '',
        )) {
      final token = auth.createToken(
        role: 'barbero',
        barberId: barbero['id'] as String,
      );
      return _sessionResponse(
        auth.validateToken(token)!,
        nombre: barbero['nombre'] as String,
      );
    }

    return errorResponse(401, 'Credenciales inválidas.');
  }

  Response _sessionResponse(AuthTokenInfo info, {required String nombre}) {
    return jsonResponse({
      'token': info.token,
      'expiresAt': info.expiresAt.toUtc().toIso8601String(),
      'rol': info.role,
      'barberoId': info.barberId,
      'nombre': nombre,
    });
  }

  Future<Response> _logout(Request request) async {
    auth.logout(bearerToken(request));
    return jsonResponse({'ok': true});
  }

  Future<Response> _listServices(Request request) async {
    final rows = await db.listServices();
    return jsonResponse(rows.map(_serviceJson).toList());
  }

  Future<Response> _createService(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final nombre = _requiredString(body, 'nombre');
    final duracion = _requiredInt(body, 'duracionMinutos');
    final precio = _requiredDouble(body, 'precio');
    if (duracion <= 0 || precio <= 0) {
      throw const ApiException(
        400,
        'La duración y el precio deben ser mayores a cero.',
      );
    }

    final idBody = (body['id'] as String?)?.trim();
    final id = idBody == null || idBody.isEmpty
        ? 'SRV-${DateTime.now().microsecondsSinceEpoch}'
        : idBody;

    await db.insertService(
      id: id,
      nombre: nombre,
      duracionMinutos: duracion,
      precio: precio,
    );

    final service = await db.findService(id);
    return jsonResponse(_serviceJson(service!), status: 201);
  }

  Future<Response> _updatePrice(Request request, String id) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final precio = _requiredDouble(body, 'precio');
    if (precio <= 0) {
      throw const ApiException(400, 'El precio debe ser mayor a cero.');
    }

    final updated = await db.updateServicePrice(id, precio);
    if (!updated) {
      return errorResponse(404, 'Servicio no encontrado.');
    }

    final service = await db.findService(id);
    return jsonResponse(_serviceJson(service!));
  }

  Future<Response> _getConfig(Request request) async {
    final config = await db.getConfig();
    return jsonResponse(_configJson(config));
  }

  Future<Response> _updateConfig(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final apertura = _requiredString(body, 'apertura');
    final cierre = _requiredString(body, 'cierre');
    final duracion = _requiredInt(body, 'duracionBloqueMinutos');
    final diasLaborales = _diasLaborales(body['diasLaborales']);

    ServerAvailability.validateConfig(
      apertura: apertura,
      cierre: cierre,
      duracionBloqueMinutos: duracion,
      diasLaborales: diasLaborales,
    );

    await db.updateConfig(
      apertura: apertura,
      cierre: cierre,
      duracionBloqueMinutos: duracion,
      diasLaborales: diasLaborales,
    );

    final config = await db.getConfig();
    return jsonResponse(_configJson(config));
  }

  Future<Response> _occupied(Request request) async {
    final fecha = request.url.queryParameters['fecha']?.trim() ?? '';
    _validarFecha(fecha);
    final barberoId = _queryBarberoId(request);
    final rows = await db.occupiedByDate(fecha, barberoId: barberoId);
    return jsonResponse(
      rows
          .map(
            (row) => {
              'hora': row['hora'],
              'duracionMinutos': row['servicio_duracion'],
              'barberoId': row['barbero_id'],
            },
          )
          .toList(),
    );
  }

  String? _queryBarberoId(Request request) {
    final barberoId = request.url.queryParameters['barberoId']?.trim();
    return barberoId == null || barberoId.isEmpty ? null : barberoId;
  }

  Future<Response> _listBloqueos(Request request) async {
    final fecha = request.url.queryParameters['fecha']?.trim() ?? '';
    _validarFecha(fecha);
    final rows = await db.listBloqueos(fecha);
    return jsonResponse(rows.map(_bloqueoJson).toList());
  }

  Future<Response> _createBloqueo(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final fechaYMD = _requiredString(body, 'fechaYMD');
    _validarFecha(fechaYMD);
    final todoElDia = _boolOrDefault(body, 'todoElDia');

    String? horaInicio;
    String? horaFin;
    if (!todoElDia) {
      horaInicio = _requiredString(body, 'horaInicio');
      horaFin = _requiredString(body, 'horaFin');
      _validarHora(horaInicio);
      _validarHora(horaFin);
      if (horaInicio.compareTo(horaFin) >= 0) {
        throw const ApiException(
          400,
          'El bloqueo debe comenzar antes de terminar.',
        );
      }
    }

    final idBody = (body['id'] as String?)?.trim();
    final id = idBody == null || idBody.isEmpty
        ? 'BLQ-${DateTime.now().microsecondsSinceEpoch}'
        : idBody;

    await db.insertBloqueo(
      id: id,
      fechaYMD: fechaYMD,
      todoElDia: todoElDia,
      horaInicio: horaInicio,
      horaFin: horaFin,
      motivo: _optionalString(body, 'motivo'),
    );

    final row = (await db.listBloqueos(fechaYMD)).firstWhere(
      (item) => item['id'] == id,
    );
    return jsonResponse(_bloqueoJson(row), status: 201);
  }

  Future<Response> _deleteBloqueo(Request request, String id) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final deleted = await db.deleteBloqueo(id);
    if (!deleted) {
      return errorResponse(404, 'Bloqueo no encontrado.');
    }
    return jsonResponse({'ok': true});
  }

  Future<Response> _listPausas(Request request) async {
    final rows = await db.listPausas();
    return jsonResponse(rows.map(_pausaJson).toList());
  }

  Future<Response> _createPausa(Request request) async {
    final (unauthorized, info) = await _autenticar(request);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final tipoRaw = _optionalString(body, 'tipo') ?? 'semanal';
    if (tipoRaw != 'semanal' && tipoRaw != 'fecha' && tipoRaw != 'rango') {
      throw const ApiException(
        400,
        'El tipo de pausa debe ser semanal, fecha o rango.',
      );
    }

    List<int> diasSemana = const [];
    String? fechaInicio;
    String? fechaFin;
    if (tipoRaw == 'semanal') {
      diasSemana = _diasSemana(body['diasSemana']);
    } else if (tipoRaw == 'fecha') {
      fechaInicio = _requiredString(body, 'fechaInicio');
      _validarFecha(fechaInicio);
      fechaFin = fechaInicio;
    } else {
      fechaInicio = _requiredString(body, 'fechaInicio');
      fechaFin = _requiredString(body, 'fechaFin');
      _validarFecha(fechaInicio);
      _validarFecha(fechaFin);
      if (fechaInicio.compareTo(fechaFin) > 0) {
        throw const ApiException(
          400,
          'La fecha de fin no puede ser anterior a la de inicio.',
        );
      }
    }

    final todoElDia = _boolOrDefault(body, 'todoElDia');
    String? horaInicio;
    String? horaFin;
    if (!todoElDia) {
      horaInicio = _requiredString(body, 'horaInicio');
      horaFin = _requiredString(body, 'horaFin');
      _validarHora(horaInicio);
      _validarHora(horaFin);
      if (horaInicio.compareTo(horaFin) >= 0) {
        throw const ApiException(
          400,
          'La pausa debe comenzar antes de terminar.',
        );
      }

      final config = await db.getConfig();
      try {
        ServerAvailability.validatePausa(
          apertura: config['apertura'] as String,
          cierre: config['cierre'] as String,
          horaInicio: horaInicio,
          horaFin: horaFin,
        );
      } on FormatException catch (error) {
        throw ApiException(400, error.message);
      }
    }

    final barberoId = _optionalString(body, 'barberoId');
    if (info!.esBarbero) {
      final propioId = info.barberId;
      if (propioId == null || barberoId != propioId) {
        return errorResponse(
          403,
          'Un barbero solo puede crear sus propias pausas.',
        );
      }
    }
    if (barberoId != null) {
      final barbero = await db.findBarber(barberoId);
      if (barbero == null) {
        return errorResponse(404, 'Barbero no encontrado.');
      }
    }

    final idBody = (body['id'] as String?)?.trim();
    final id = idBody == null || idBody.isEmpty
        ? 'PAU-${DateTime.now().microsecondsSinceEpoch}'
        : idBody;
    final dias = tipoRaw == 'semanal'
        ? (diasSemana.toList()..sort()).join(',')
        : null;

    await db.insertPausa(
      id: id,
      tipo: tipoRaw,
      diasSemana: dias,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      todoElDia: todoElDia,
      horaInicio: todoElDia ? null : horaInicio,
      horaFin: todoElDia ? null : horaFin,
      barberoId: barberoId,
    );

    final row = await db.findPausa(id);
    return jsonResponse(_pausaJson(row!), status: 201);
  }

  Future<Response> _deletePausa(Request request, String id) async {
    final (unauthorized, info) = await _autenticar(request);
    if (unauthorized != null) return unauthorized;

    final pausa = await db.findPausa(id);
    if (pausa == null) {
      return errorResponse(404, 'Pausa no encontrada.');
    }
    if (info!.esBarbero && pausa['barbero_id'] != info.barberId) {
      return errorResponse(
        403,
        'Un barbero solo puede eliminar sus propias pausas.',
      );
    }

    await db.deletePausa(id);
    return jsonResponse({'ok': true});
  }

  Future<Response> _createAppointment(Request request) async {
    final body = await readJson(request);

    final clienteNombre = _requiredString(body, 'clienteNombre');
    final clienteTelefono = _requiredString(body, 'clienteTelefono');
    final servicioId = _requiredString(body, 'servicioId');
    final fechaYMD = _requiredString(body, 'fechaYMD');
    final hora = _requiredString(body, 'hora');
    _validarFecha(fechaYMD);
    _validarHora(hora);

    final service = await db.findService(servicioId);
    if (service == null) {
      return errorResponse(404, 'Servicio no encontrado.');
    }

    final config = await db.getConfig();
    final bloqueos = await db.listBloqueos(fechaYMD);
    final pausas = await db.listPausas();

    final tokenInfo = auth.validateToken(bearerToken(request));
    AuthTokenInfo? barberoLogueado;
    if (tokenInfo != null && tokenInfo.esBarbero) {
      final barberoId = tokenInfo.barberId;
      final barbero = barberoId == null ? null : await db.findBarber(barberoId);
      if (barbero != null && (barbero['activo'] as int? ?? 0) == 1) {
        barberoLogueado = tokenInfo;
      }
    }

    String? barberoIdSolicitado = (body['barberoId'] as String?)?.trim();
    if (barberoIdSolicitado != null && barberoIdSolicitado.isEmpty) {
      barberoIdSolicitado = null;
    }

    if (barberoLogueado != null) {
      if (barberoIdSolicitado != null &&
          barberoIdSolicitado != barberoLogueado.barberId) {
        return errorResponse(
          403,
          'Un barbero solo puede agendar sus propios turnos.',
        );
      }
      barberoIdSolicitado = barberoLogueado.barberId;
    }

    List<Map<String, dynamic>> candidatos;
    if (barberoIdSolicitado != null) {
      final barbero = await db.findBarber(barberoIdSolicitado);
      if (barbero == null || (barbero['activo'] as int? ?? 0) != 1) {
        return errorResponse(409, 'El horario no está disponible.');
      }
      candidatos = [barbero];
    } else {
      candidatos = await db.listBarbers(soloActivos: true);
    }

    Map<String, dynamic>? barberoElegido;
    for (final barbero in candidatos) {
      final occupied = await db.occupiedByDate(
        fechaYMD,
        barberoId: barbero['id'] as String,
      );
      final disponible = ServerAvailability.isAvailable(
        fechaYMD: fechaYMD,
        hora: hora,
        config: config,
        service: service,
        occupied: occupied,
        bloqueos: bloqueos,
        pausas: pausas,
        barberoId: barbero['id'] as String,
      );
      if (disponible) {
        barberoElegido = barbero;
        break;
      }
    }

    if (barberoElegido == null) {
      return errorResponse(409, 'El horario no está disponible.');
    }

    final idBody = (body['id'] as String?)?.trim();
    final id = idBody == null || idBody.isEmpty
        ? 'TRN-${DateTime.now().microsecondsSinceEpoch}'
        : idBody;

    try {
      await db.insertAppointment(
        id: id,
        clienteNombre: clienteNombre,
        clienteTelefono: clienteTelefono,
        servicioId: servicioId,
        servicioNombre: service['nombre'] as String,
        servicioDuracion: service['duracion_minutos'] as int,
        servicioPrecio: (service['precio'] as num).toDouble(),
        fechaYMD: fechaYMD,
        hora: hora,
        barberoId: barberoElegido['id'] as String,
        barberoNombre: barberoElegido['nombre'] as String,
      );
    } on DatabaseException {
      return errorResponse(409, 'El horario no está disponible.');
    }

    final appointment = await db.findAppointment(id);
    return jsonResponse(_appointmentJson(appointment!), status: 201);
  }

  Future<Response> _listAppointments(Request request) async {
    final (unauthorized, info) = await _autenticar(request);
    if (unauthorized != null) return unauthorized;

    final fecha = request.url.queryParameters['fecha']?.trim();
    final telefono = request.url.queryParameters['telefono']?.trim();

    if (info!.esBarbero) {
      if (telefono != null && telefono.isNotEmpty) {
        return errorResponse(
          403,
          'No tenés permisos para consultar el historial.',
        );
      }
      if (fecha == null || fecha.isEmpty) {
        throw const ApiException(
          400,
          'Indicá fecha para consultar la agenda.',
        );
      }
      final rows = await db.appointmentsByDate(
        fecha,
        barberoId: info.barberId,
      );
      return jsonResponse(rows.map(_appointmentJson).toList());
    }

    if ((fecha == null || fecha.isEmpty) &&
        (telefono == null || telefono.isEmpty)) {
      throw const ApiException(
        400,
        'Indicá fecha o telefono para consultar turnos.',
      );
    }

    final rows = fecha != null && fecha.isNotEmpty
        ? await db.appointmentsByDate(
            fecha,
            barberoId: _queryBarberoId(request),
          )
        : await db.appointmentsByPhone(telefono!);

    return jsonResponse(rows.map(_appointmentJson).toList());
  }

  Future<Response> _cancelAppointment(Request request, String id) async {
    final (unauthorized, info) = await _autenticar(request);
    if (unauthorized != null) return unauthorized;

    final appointment = await db.findAppointment(id);
    if (appointment == null) {
      return errorResponse(404, 'Turno no encontrado.');
    }
    if (info!.esBarbero && appointment['barbero_id'] != info.barberId) {
      return errorResponse(
        403,
        'No podés cancelar turnos de otro barbero.',
      );
    }

    final canceled = await db.cancelAppointment(id);
    if (!canceled) {
      return errorResponse(404, 'Turno no encontrado o ya cancelado.');
    }

    return jsonResponse({'ok': true});
  }

  Future<Response> _listActiveBarbers(Request request) async {
    final rows = await db.listBarbers(soloActivos: true);
    return jsonResponse(
      rows
          .map(
            (row) => {
              'id': row['id'],
              'nombre': row['nombre'],
            },
          )
          .toList(),
    );
  }

  Future<Response> _listBarbers(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final rows = await db.listBarbers();
    return jsonResponse(rows.map(_barberoJson).toList());
  }

  Future<Response> _createBarber(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final nombre = _requiredString(body, 'nombre');
    final usuario = _requiredString(body, 'usuario');
    final password = _requiredString(body, 'password');

    final existente = await db.findBarberByUsuario(usuario);
    if (existente != null) {
      throw const ApiException(409, 'Ya existe un barbero con ese usuario.');
    }

    final id = 'BAR-${DateTime.now().microsecondsSinceEpoch}';
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(password, salt);
    await db.insertBarber(
      id: id,
      nombre: nombre,
      usuario: usuario,
      passwordHash: hash,
      passwordSalt: salt,
    );

    final row = await db.findBarber(id);
    return jsonResponse(_barberoJson(row!), status: 201);
  }

  Future<Response> _updateBarber(Request request, String id) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final existente = await db.findBarber(id);
    if (existente == null) {
      return errorResponse(404, 'Barbero no encontrado.');
    }

    final body = await readJson(request);
    final nombre = body.containsKey('nombre')
        ? _requiredString(body, 'nombre')
        : existente['nombre'] as String;
    final usuario = body.containsKey('usuario')
        ? _requiredString(body, 'usuario')
        : existente['usuario'] as String;

    final activoRaw = body['activo'];
    final bool activo;
    if (activoRaw == null) {
      activo = (existente['activo'] as int? ?? 0) == 1;
    } else if (activoRaw is bool) {
      activo = activoRaw;
    } else {
      throw const ApiException(400, 'El campo activo debe ser booleano.');
    }

    final porUsuario = await db.findBarberByUsuario(usuario);
    if (porUsuario != null && porUsuario['id'] != id) {
      throw const ApiException(409, 'Ya existe un barbero con ese usuario.');
    }

    String? passwordHash;
    String? passwordSalt;
    final passwordRaw = body['password'];
    if (passwordRaw != null) {
      if (passwordRaw is! String) {
        throw const ApiException(400, 'El campo password debe ser texto.');
      }
      if (passwordRaw.isNotEmpty) {
        passwordSalt = PasswordHasher.generateSalt();
        passwordHash = PasswordHasher.hashPassword(passwordRaw, passwordSalt);
      }
    }

    final updated = await db.updateBarber(
      id: id,
      nombre: nombre,
      usuario: usuario,
      activo: activo,
      passwordHash: passwordHash,
      passwordSalt: passwordSalt,
    );
    if (!updated) {
      return errorResponse(404, 'Barbero no encontrado.');
    }

    final row = await db.findBarber(id);
    return jsonResponse(_barberoJson(row!));
  }

  Future<Response> _listGallery(Request request) async {
    final rows = await db.listGalleryPhotos();
    return jsonResponse(rows.map(_fotoGaleriaJson).toList());
  }

  Future<Response> _galleryImage(Request request, String id) async {
    final row = await db.findGalleryPhoto(id);
    if (row == null) {
      return errorResponse(404, 'No se encontró la foto.');
    }

    final bytes = row['bytes'];
    if (bytes is! List<int>) {
      return errorResponse(500, 'La imagen almacenada no es válida.');
    }

    return Response.ok(
      bytes,
      headers: {
        'content-type': row['content_type'] as String,
        'cache-control': 'public, max-age=3600',
      },
    );
  }

  Future<Response> _uploadGalleryPhoto(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final contentType = _requiredString(body, 'contentType').toLowerCase();
    if (!allowedGalleryContentTypes.contains(contentType)) {
      throw const ApiException(
        400,
        'Formato de imagen no permitido. Usá JPG, PNG o WebP.',
      );
    }

    final dataBase64 = _requiredString(body, 'dataBase64');
    List<int> bytes;
    try {
      bytes = base64Decode(dataBase64);
    } on FormatException {
      throw const ApiException(400, 'La imagen no es válida.');
    }

    if (bytes.isEmpty) {
      throw const ApiException(400, 'La imagen está vacía.');
    }
    if (bytes.length > maxGalleryPhotoBytes) {
      throw const ApiException(400, 'La imagen supera el máximo de 5 MB.');
    }
    if (detectGalleryImageContentType(bytes) != contentType) {
      throw const ApiException(
        400,
        'El contenido de la imagen no coincide con el formato.',
      );
    }

    final fotos = await db.listGalleryPhotos();
    if (fotos.length >= maxGalleryPhotos) {
      throw const ApiException(400, 'La galería permite hasta 12 fotos.');
    }

    final id = 'GAL-${DateTime.now().microsecondsSinceEpoch}';
    final orden = await db.insertGalleryPhoto(
      id: id,
      contentType: contentType,
      bytes: bytes,
    );
    return jsonResponse({
      'id': id,
      'contentType': contentType,
      'orden': orden,
    }, status: 201);
  }

  Future<Response> _reorderGallery(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final body = await readJson(request);
    final idsRaw = body['ids'];
    if (idsRaw is! List || idsRaw.any((id) => id is! String)) {
      throw const ApiException(
        400,
        'El campo ids debe ser una lista de textos.',
      );
    }

    final ids = idsRaw.cast<String>();
    final fotos = await db.listGalleryPhotos();
    final idsActuales = fotos.map((foto) => foto['id'] as String).toSet();
    final idsNuevos = ids.toSet();
    if (ids.length != fotos.length ||
        idsNuevos.length != ids.length ||
        !idsActuales.containsAll(idsNuevos)) {
      throw const ApiException(
        400,
        'La lista de ids debe incluir todas las fotos de la galería.',
      );
    }

    await db.reorderGalleryPhotos(ids);
    final actualizadas = await db.listGalleryPhotos();
    return jsonResponse(actualizadas.map(_fotoGaleriaJson).toList());
  }

  Future<Response> _deleteGalleryPhoto(Request request, String id) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    final deleted = await db.deleteGalleryPhoto(id);
    if (!deleted) {
      return errorResponse(404, 'No se encontró la foto.');
    }
    return jsonResponse({'ok': true});
  }

  Future<Response> _resetDemo(Request request) async {
    final (unauthorized, _) = await _autenticar(request, soloAdmin: true);
    if (unauthorized != null) return unauthorized;

    if (!demoResetEnabled) {
      return errorResponse(403, 'El reset de demo está deshabilitado.');
    }

    await db.resetDemo();
    return jsonResponse({'ok': true});
  }

  Map<String, dynamic> _serviceJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'nombre': row['nombre'],
      'duracionMinutos': row['duracion_minutos'],
      'precio': (row['precio'] as num).toDouble(),
    };
  }

  Map<String, dynamic> _configJson(Map<String, dynamic> row) {
    return {
      'apertura': row['apertura'],
      'cierre': row['cierre'],
      'duracionBloqueMinutos': row['duracion_bloque_minutos'],
      'diasLaborales': _parseDiasLaborales(row['dias_laborales'] as String?),
    };
  }

  Map<String, dynamic> _bloqueoJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'fechaYMD': row['fecha_ymd'],
      'todoElDia': (row['todo_el_dia'] as int? ?? 0) == 1,
      'horaInicio': row['hora_inicio'],
      'horaFin': row['hora_fin'],
      'motivo': row['motivo'],
    };
  }

  Map<String, dynamic> _pausaJson(Map<String, dynamic> row) {
    final tipo = row['tipo'] as String? ?? 'semanal';
    return {
      'id': row['id'],
      'tipo': tipo,
      'diasSemana': tipo == 'semanal'
          ? _parseDiasLaborales(row['dias_semana'] as String?)
          : const <int>[],
      'fechaInicio': row['fecha_inicio'],
      'fechaFin': row['fecha_fin'],
      'todoElDia': (row['todo_el_dia'] as int? ?? 0) == 1,
      'horaInicio': row['hora_inicio'],
      'horaFin': row['hora_fin'],
      'barberoId': row['barbero_id'],
    };
  }

  Map<String, dynamic> _fotoGaleriaJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'contentType': row['content_type'],
      'orden': (row['orden'] as num).toInt(),
    };
  }

  Map<String, dynamic> _barberoJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'nombre': row['nombre'],
      'usuario': row['usuario'],
      'activo': (row['activo'] as int? ?? 0) == 1,
    };
  }

  Map<String, dynamic> _appointmentJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'clienteNombre': row['cliente_nombre'],
      'clienteTelefono': row['cliente_telefono'],
      'servicioId': row['servicio_id'],
      'servicioNombre': row['servicio_nombre'],
      'servicioDuracion': row['servicio_duracion'],
      'servicioPrecio': (row['servicio_precio'] as num).toDouble(),
      'fechaYMD': row['fecha_ymd'],
      'hora': row['hora'],
      'barberoId': row['barbero_id'],
      'barberoNombre': row['barbero_nombre'],
      'estado': row['estado'],
    };
  }

  String _requiredString(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value is! String || value.trim().isEmpty) {
      throw ApiException(400, 'El campo $key es obligatorio.');
    }
    return value.trim();
  }

  List<int> _diasLaborales(Object? value) {
    if (value == null) {
      return const [1, 2, 3, 4, 5, 6, 7];
    }
    if (value is! List) {
      throw const ApiException(400, 'diasLaborales debe ser una lista.');
    }
    final dias = value
        .whereType<num>()
        .map((dia) => dia.toInt())
        .where((dia) => dia >= 1 && dia <= 7)
        .toSet()
        .toList()
      ..sort();
    if (dias.isEmpty) {
      throw const ApiException(
        400,
        'Seleccioná al menos un día de atención.',
      );
    }
    return dias;
  }

  List<int> _diasSemana(Object? value) {
    if (value == null) {
      throw const ApiException(400, 'diasSemana es obligatorio.');
    }
    if (value is! List) {
      throw const ApiException(400, 'diasSemana debe ser una lista.');
    }
    final dias = value
        .whereType<num>()
        .map((dia) => dia.toInt())
        .where((dia) => dia >= 1 && dia <= 7)
        .toSet()
        .toList()
      ..sort();
    if (dias.isEmpty) {
      throw const ApiException(
        400,
        'Seleccioná al menos un día válido para la pausa.',
      );
    }
    return dias;
  }

  List<int> _parseDiasLaborales(String? value) {
    if (value == null || value.trim().isEmpty) {
      return const [1, 2, 3, 4, 5, 6, 7];
    }
    final dias = value
        .split(',')
        .map((dia) => int.tryParse(dia.trim()))
        .whereType<int>()
        .where((dia) => dia >= 1 && dia <= 7)
        .toSet()
        .toList()
      ..sort();
    return dias.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : dias;
  }

  String? _optionalString(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value == null) return null;
    if (value is! String) {
      throw ApiException(400, 'El campo $key debe ser texto.');
    }
    final texto = value.trim();
    return texto.isEmpty ? null : texto;
  }

  bool _boolOrDefault(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value == null) return false;
    if (value is bool) return value;
    throw ApiException(400, 'El campo $key debe ser booleano.');
  }

  int _requiredInt(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw ApiException(400, 'El campo $key debe ser numérico.');
    }
    return parsed;
  }

  double _requiredDouble(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value is num) return value.toDouble();
    final parsed = double.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw ApiException(400, 'El campo $key debe ser numérico.');
    }
    return parsed;
  }

  void _validarFecha(String fecha) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha)) {
      throw const ApiException(400, 'La fecha debe tener formato YYYY-MM-DD.');
    }
  }

  void _validarHora(String hora) {
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(hora)) {
      throw const ApiException(400, 'La hora debe tener formato HH:MM.');
    }
  }

  Middleware _cors() {
    final headers = {
      'access-control-allow-origin': corsOrigin,
      'access-control-allow-methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
      'access-control-allow-headers': 'Content-Type, Authorization',
    };

    return (inner) {
      return (request) async {
        if (request.method == 'OPTIONS') {
          return Response(204, headers: headers);
        }
        final response = await inner(request);
        return response.change(headers: headers);
      };
    };
  }

  Middleware _errors() {
    return (inner) {
      return (request) async {
        try {
          return await inner(request);
        } on ApiException catch (error) {
          return errorResponse(error.status, error.message);
        } on FormatException catch (error) {
          return errorResponse(400, error.message);
        } on DatabaseException catch (error) {
          if (error.isUniqueConstraintError()) {
            return errorResponse(409, 'El horario ya está reservado.');
          }
          stderr.writeln('Error de base de datos: $error');
          return errorResponse(500, 'Error de base de datos.');
        } on StateError catch (error) {
          stderr.writeln('Error de estado: $error');
          return errorResponse(500, 'Error interno del servidor.');
        } catch (error) {
          stderr.writeln('Error interno: $error');
          return errorResponse(500, 'Error interno del servidor.');
        }
      };
    };
  }
}
