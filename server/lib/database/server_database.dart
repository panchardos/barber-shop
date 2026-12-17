import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class ServerDatabase {
  static const String defaultBarberId = 'BAR-1';
  static const String defaultBarberName = 'Barbero 1';
  static const String defaultBarberUser = 'barbero1';

  final Database _db;

  ServerDatabase._(this._db);

  static Future<ServerDatabase> open({
    String? path,
    DatabaseFactory? factory,
  }) async {
    sqfliteFfiInit();
    final dbFactory = factory ?? databaseFactoryFfi;
    final dbPath = path ?? 'data/demo.db';

    if (dbPath != inMemoryDatabasePath) {
      Directory(p.dirname(dbPath)).createSync(recursive: true);
    }

    final database = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 9,
        onCreate: (db, version) async {
          await _createSchema(db);
          await _seed(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE config ADD COLUMN pausa_inicio TEXT');
            await db.execute('ALTER TABLE config ADD COLUMN pausa_fin TEXT');
          }
          if (oldVersion < 3) {
            await _createBloqueosTable(db);
          }
          if (oldVersion < 4) {
            await db.execute(
              "ALTER TABLE config ADD COLUMN dias_laborales TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7'",
            );
          }
          if (oldVersion < 5) {
            await _createGaleriaTable(db);
          }
          if (oldVersion < 6) {
            await _createGaleriaImportsTable(db);
          }
          if (oldVersion < 7) {
            await _migrateToV7(db);
          }
          if (oldVersion < 8) {
            await _migrateToV8(db);
          }
          if (oldVersion < 9) {
            await _migrateToV9(db);
          }
        },
      ),
    );

    final result = ServerDatabase._(database);
    await result._seedIfEmpty();
    return result;
  }

  Future<void> close() => _db.close();

  Future<void> _seedIfEmpty() async {
    final services = await _db.query('services', limit: 1);
    final config = await _db.query('config', where: 'id = 1', limit: 1);
    if (services.isEmpty || config.isEmpty) {
      await _db.transaction((txn) async {
        await _seed(txn);
      });
    }
  }

  static Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE services (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        duracion_minutos INTEGER NOT NULL,
        precio REAL NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE config (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        apertura TEXT NOT NULL,
        cierre TEXT NOT NULL,
        duracion_bloque_minutos INTEGER NOT NULL,
        pausa_inicio TEXT,
        pausa_fin TEXT,
        dias_laborales TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE appointments (
        id TEXT PRIMARY KEY,
        cliente_nombre TEXT NOT NULL,
        cliente_telefono TEXT NOT NULL,
        servicio_id TEXT NOT NULL,
        servicio_nombre TEXT NOT NULL,
        servicio_duracion INTEGER NOT NULL,
        servicio_precio REAL NOT NULL,
        fecha_ymd TEXT NOT NULL,
        hora TEXT NOT NULL,
        barbero_id TEXT,
        barbero_nombre TEXT,
        estado TEXT NOT NULL DEFAULT 'reservado',
        created_at TEXT NOT NULL,
        canceled_at TEXT
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_appointments_activos
      ON appointments (fecha_ymd, hora, barbero_id)
      WHERE estado = 'reservado'
    ''');

    await _createBloqueosTable(db);
    await _createBarbersTable(db);
    await _createGaleriaTable(db);
    await _createGaleriaImportsTable(db);
    await _createPausasTable(db);
  }

  static Future<void> _migrateToV8(DatabaseExecutor db) async {
    await _createPausasTableV8(db);

    final configs = await db.query('config', where: 'id = 1', limit: 1);
    if (configs.isEmpty) return;

    final pausaInicio = configs.first['pausa_inicio'] as String?;
    final pausaFin = configs.first['pausa_fin'] as String?;
    final now = DateTime.now().toUtc().toIso8601String();

    if (pausaInicio != null &&
        pausaInicio.trim().isNotEmpty &&
        pausaFin != null &&
        pausaFin.trim().isNotEmpty) {
      await db.insert('pausas', {
        'id': 'PAU-MIGRADA',
        'dias_semana': '1,2,3,4,5,6,7',
        'hora_inicio': pausaInicio,
        'hora_fin': pausaFin,
        'barbero_id': null,
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    await db.update(
      'config',
      {'pausa_inicio': null, 'pausa_fin': null, 'updated_at': now},
      where: 'id = 1',
    );
  }

  static Future<void> _createPausasTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE pausas (
        id TEXT PRIMARY KEY,
        tipo TEXT NOT NULL DEFAULT 'semanal',
        dias_semana TEXT,
        fecha_inicio TEXT,
        fecha_fin TEXT,
        todo_el_dia INTEGER NOT NULL DEFAULT 0,
        hora_inicio TEXT,
        hora_fin TEXT,
        barbero_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createPausasTableV8(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE pausas (
        id TEXT PRIMARY KEY,
        dias_semana TEXT NOT NULL,
        hora_inicio TEXT NOT NULL,
        hora_fin TEXT NOT NULL,
        barbero_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _migrateToV9(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE pausas_v9 (
        id TEXT PRIMARY KEY,
        tipo TEXT NOT NULL DEFAULT 'semanal',
        dias_semana TEXT,
        fecha_inicio TEXT,
        fecha_fin TEXT,
        todo_el_dia INTEGER NOT NULL DEFAULT 0,
        hora_inicio TEXT,
        hora_fin TEXT,
        barbero_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      INSERT INTO pausas_v9 (
        id, tipo, dias_semana, fecha_inicio, fecha_fin, todo_el_dia,
        hora_inicio, hora_fin, barbero_id, created_at
      )
      SELECT
        id, 'semanal', dias_semana, NULL, NULL, 0,
        hora_inicio, hora_fin, barbero_id, created_at
      FROM pausas
    ''');
    await db.execute('DROP TABLE pausas');
    await db.execute('ALTER TABLE pausas_v9 RENAME TO pausas');
  }

  static Future<void> _migrateToV7(DatabaseExecutor db) async {
    await _createBarbersTable(db);
    await db.execute('ALTER TABLE appointments ADD COLUMN barbero_id TEXT');
    await db.execute(
      'ALTER TABLE appointments ADD COLUMN barbero_nombre TEXT',
    );

    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert('barbers', {
      'id': defaultBarberId,
      'nombre': defaultBarberName,
      'usuario': defaultBarberUser,
      'password_hash': '',
      'password_salt': '',
      'activo': 1,
      'created_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    await db.execute(
      "UPDATE appointments SET barbero_id = ?, barbero_nombre = ? WHERE barbero_id IS NULL",
      [defaultBarberId, defaultBarberName],
    );
    await db.execute('DROP INDEX IF EXISTS idx_appointments_activos');
    await db.execute('''
      CREATE UNIQUE INDEX idx_appointments_activos
      ON appointments (fecha_ymd, hora, barbero_id)
      WHERE estado = 'reservado'
    ''');
  }

  static Future<void> _createBloqueosTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE bloqueos (
        id TEXT PRIMARY KEY,
        fecha_ymd TEXT NOT NULL,
        todo_el_dia INTEGER NOT NULL DEFAULT 0,
        hora_inicio TEXT,
        hora_fin TEXT,
        motivo TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createBarbersTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE barbers (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        usuario TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        activo INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createGaleriaTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE gallery_photos (
        id TEXT PRIMARY KEY,
        content_type TEXT NOT NULL,
        bytes BLOB NOT NULL,
        orden INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createGaleriaImportsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE gallery_imports (
        nombre_archivo TEXT PRIMARY KEY,
        imported_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _seed(DatabaseExecutor db) async {
    final now = DateTime.now().toUtc().toIso8601String();

    const services = [
      ('1', 'Corte Tradicional', 30, 5000.0),
      ('2', 'Arreglo de Barba', 30, 3000.0),
      ('3', 'Corte + Barba', 45, 7500.0),
      ('4', 'Perfilado de Cejas', 15, 2000.0),
    ];

    for (final service in services) {
      await db.insert('services', {
        'id': service.$1,
        'nombre': service.$2,
        'duracion_minutos': service.$3,
        'precio': service.$4,
        'created_at': now,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    await db.insert('config', {
      'id': 1,
      'apertura': '09:00',
      'cierre': '20:00',
      'duracion_bloque_minutos': 30,
      'pausa_inicio': null,
      'pausa_fin': null,
      'dias_laborales': '1,2,3,4,5,6,7',
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    await db.insert('barbers', {
      'id': defaultBarberId,
      'nombre': defaultBarberName,
      'usuario': defaultBarberUser,
      'password_hash': '',
      'password_salt': '',
      'activo': 1,
      'created_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Map<String, dynamic>>> listServices() {
    return _db.query('services', orderBy: 'id ASC');
  }

  Future<Map<String, dynamic>?> findService(String id) async {
    final rows = await _db.query(
      'services',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertService({
    required String id,
    required String nombre,
    required int duracionMinutos,
    required double precio,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _db.insert('services', {
      'id': id,
      'nombre': nombre,
      'duracion_minutos': duracionMinutos,
      'precio': precio,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<bool> updateServicePrice(String id, double precio) async {
    final count = await _db.update(
      'services',
      {
        'precio': precio,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<Map<String, dynamic>> getConfig() async {
    final rows = await _db.query('config', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      throw StateError('No hay configuración cargada.');
    }
    return rows.first;
  }

  Future<void> updateConfig({
    required String apertura,
    required String cierre,
    required int duracionBloqueMinutos,
    required List<int> diasLaborales,
  }) async {
    final dias = (diasLaborales.toList()..sort()).join(',');
    final count = await _db.update('config', {
      'apertura': apertura,
      'cierre': cierre,
      'duracion_bloque_minutos': duracionBloqueMinutos,
      'pausa_inicio': null,
      'pausa_fin': null,
      'dias_laborales': dias,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, where: 'id = 1');

    if (count == 0) {
      await _db.insert('config', {
        'id': 1,
        'apertura': apertura,
        'cierre': cierre,
        'duracion_bloque_minutos': duracionBloqueMinutos,
        'pausa_inicio': null,
        'pausa_fin': null,
        'dias_laborales': dias,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  Future<List<Map<String, dynamic>>> listBarbers({bool soloActivos = false}) {
    return _db.query(
      'barbers',
      where: soloActivos ? 'activo = 1' : null,
      orderBy: soloActivos
          ? 'nombre COLLATE NOCASE ASC'
          : 'activo DESC, nombre COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> findBarber(String id) async {
    final rows = await _db.query(
      'barbers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>?> findBarberByUsuario(String usuario) async {
    final rows = await _db.query(
      'barbers',
      where: 'LOWER(usuario) = LOWER(?)',
      whereArgs: [usuario],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertBarber({
    required String id,
    required String nombre,
    required String usuario,
    required String passwordHash,
    required String passwordSalt,
    bool activo = true,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _db.insert('barbers', {
      'id': id,
      'nombre': nombre,
      'usuario': usuario,
      'password_hash': passwordHash,
      'password_salt': passwordSalt,
      'activo': activo ? 1 : 0,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<bool> updateBarber({
    required String id,
    required String nombre,
    required String usuario,
    required bool activo,
    String? passwordHash,
    String? passwordSalt,
  }) async {
    final data = <String, dynamic>{
      'nombre': nombre,
      'usuario': usuario,
      'activo': activo ? 1 : 0,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (passwordHash != null && passwordSalt != null) {
      data['password_hash'] = passwordHash;
      data['password_salt'] = passwordSalt;
    }

    final count = await _db.update(
      'barbers',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<List<Map<String, dynamic>>> appointmentsByDate(
    String fechaYMD, {
    String? barberoId,
  }) {
    final where = StringBuffer("fecha_ymd = ? AND estado = 'reservado'");
    final args = <Object?>[fechaYMD];
    if (barberoId != null) {
      where.write(' AND barbero_id = ?');
      args.add(barberoId);
    }
    return _db.query(
      'appointments',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'hora ASC, barbero_nombre ASC',
    );
  }

  Future<List<Map<String, dynamic>>> occupiedByDate(
    String fechaYMD, {
    String? barberoId,
  }) {
    final where = StringBuffer("fecha_ymd = ? AND estado = 'reservado'");
    final args = <Object?>[fechaYMD];
    if (barberoId != null) {
      where.write(' AND barbero_id = ?');
      args.add(barberoId);
    }
    return _db.query(
      'appointments',
      columns: ['hora', 'servicio_duracion', 'barbero_id'],
      where: where.toString(),
      whereArgs: args,
    );
  }

  Future<List<Map<String, dynamic>>> appointmentsByPhone(String telefono) {
    return _db.query(
      'appointments',
      where: 'cliente_telefono = ?',
      whereArgs: [telefono],
      orderBy: 'fecha_ymd DESC, hora DESC',
    );
  }

  Future<Map<String, dynamic>?> findAppointment(String id) async {
    final rows = await _db.query(
      'appointments',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertAppointment({
    required String id,
    required String clienteNombre,
    required String clienteTelefono,
    required String servicioId,
    required String servicioNombre,
    required int servicioDuracion,
    required double servicioPrecio,
    required String fechaYMD,
    required String hora,
    required String barberoId,
    required String barberoNombre,
  }) async {
    await _db.insert('appointments', {
      'id': id,
      'cliente_nombre': clienteNombre,
      'cliente_telefono': clienteTelefono,
      'servicio_id': servicioId,
      'servicio_nombre': servicioNombre,
      'servicio_duracion': servicioDuracion,
      'servicio_precio': servicioPrecio,
      'fecha_ymd': fechaYMD,
      'hora': hora,
      'barbero_id': barberoId,
      'barbero_nombre': barberoNombre,
      'estado': 'reservado',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'canceled_at': null,
    });
  }

  Future<bool> cancelAppointment(String id) async {
    final count = await _db.update(
      'appointments',
      {
        'estado': 'cancelado',
        'canceled_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: "id = ? AND estado = 'reservado'",
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<List<Map<String, dynamic>>> listBloqueos(String fechaYMD) {
    return _db.query(
      'bloqueos',
      where: 'fecha_ymd = ?',
      whereArgs: [fechaYMD],
      orderBy: 'todo_el_dia DESC, hora_inicio ASC',
    );
  }

  Future<void> insertBloqueo({
    required String id,
    required String fechaYMD,
    required bool todoElDia,
    String? horaInicio,
    String? horaFin,
    String? motivo,
  }) async {
    await _db.insert('bloqueos', {
      'id': id,
      'fecha_ymd': fechaYMD,
      'todo_el_dia': todoElDia ? 1 : 0,
      'hora_inicio': horaInicio,
      'hora_fin': horaFin,
      'motivo': motivo,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> deleteBloqueo(String id) async {
    final count = await _db.delete(
      'bloqueos',
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<List<Map<String, dynamic>>> listPausas() {
    return _db.query(
      'pausas',
      orderBy: "COALESCE(hora_inicio, '') ASC, created_at ASC",
    );
  }

  Future<Map<String, dynamic>?> findPausa(String id) async {
    final rows = await _db.query(
      'pausas',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> insertPausa({
    required String id,
    required String tipo,
    String? diasSemana,
    String? fechaInicio,
    String? fechaFin,
    required bool todoElDia,
    String? horaInicio,
    String? horaFin,
    String? barberoId,
  }) async {
    await _db.insert('pausas', {
      'id': id,
      'tipo': tipo,
      'dias_semana': diasSemana,
      'fecha_inicio': fechaInicio,
      'fecha_fin': fechaFin,
      'todo_el_dia': todoElDia ? 1 : 0,
      'hora_inicio': horaInicio,
      'hora_fin': horaFin,
      'barbero_id': barberoId,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> deletePausa(String id) async {
    final count = await _db.delete(
      'pausas',
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<List<Map<String, dynamic>>> listGalleryPhotos() {
    return _db.query(
      'gallery_photos',
      columns: ['id', 'content_type', 'orden', 'created_at'],
      orderBy: 'orden ASC, created_at ASC',
    );
  }

  Future<Map<String, dynamic>?> findGalleryPhoto(String id) async {
    final rows = await _db.query(
      'gallery_photos',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insertGalleryPhoto({
    required String id,
    required String contentType,
    required List<int> bytes,
  }) {
    return _db.transaction((txn) async {
      final result = await txn.rawQuery(
        'SELECT COALESCE(MAX(orden), -1) + 1 AS siguiente FROM gallery_photos',
      );
      final orden = (result.first['siguiente'] as num).toInt();
      await txn.insert('gallery_photos', {
        'id': id,
        'content_type': contentType,
        'bytes': bytes,
        'orden': orden,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      return orden;
    });
  }

  Future<bool> deleteGalleryPhoto(String id) async {
    final count = await _db.delete(
      'gallery_photos',
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<void> reorderGalleryPhotos(List<String> ids) async {
    await _db.transaction((txn) async {
      for (var i = 0; i < ids.length; i++) {
        await txn.update(
          'gallery_photos',
          {'orden': i},
          where: 'id = ?',
          whereArgs: [ids[i]],
        );
      }
    });
  }

  Future<Set<String>> importedGalleryFiles() async {
    final rows = await _db.query(
      'gallery_imports',
      columns: ['nombre_archivo'],
    );
    return rows.map((row) => row['nombre_archivo'] as String).toSet();
  }

  Future<int?> importGalleryPhoto({
    required String id,
    required String contentType,
    required List<int> bytes,
    required String nombreArchivo,
  }) {
    return _db.transaction((txn) async {
      final existente = await txn.query(
        'gallery_imports',
        columns: ['nombre_archivo'],
        where: 'nombre_archivo = ?',
        whereArgs: [nombreArchivo],
        limit: 1,
      );
      if (existente.isNotEmpty) return null;

      final result = await txn.rawQuery(
        'SELECT COALESCE(MAX(orden), -1) + 1 AS siguiente FROM gallery_photos',
      );
      final orden = (result.first['siguiente'] as num).toInt();
      final now = DateTime.now().toUtc().toIso8601String();

      await txn.insert('gallery_photos', {
        'id': id,
        'content_type': contentType,
        'bytes': bytes,
        'orden': orden,
        'created_at': now,
      });
      await txn.insert('gallery_imports', {
        'nombre_archivo': nombreArchivo,
        'imported_at': now,
      });
      return orden;
    });
  }

  Future<void> resetDemo() async {
    await _db.transaction((txn) async {
      await txn.delete('appointments');
      await txn.delete('bloqueos');
      await txn.delete('pausas');
      await txn.delete('gallery_photos');
      await txn.delete('services');
      await txn.delete('config');
      await _seed(txn);
    });
  }
}
