import 'dart:io';

import 'package:barber_shop_server/database/server_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

void main() {
  test('migra de v6 a v7 y asigna los turnos existentes al barbero por defecto', () async {
    final dir = await Directory.systemTemp.createTemp('server_migration_');
    final path = p.join(dir.path, 'demo.db');

    sqfliteFfiInit();
    final raw = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, version) async {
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
              estado TEXT NOT NULL DEFAULT 'reservado',
              created_at TEXT NOT NULL,
              canceled_at TEXT
            )
          ''');
          await db.execute('''
            CREATE UNIQUE INDEX idx_appointments_activos
            ON appointments (fecha_ymd, hora)
            WHERE estado = 'reservado'
          ''');
          await db.insert('appointments', {
            'id': 'TRN-V6',
            'cliente_nombre': 'Cliente V6',
            'cliente_telefono': '2611234567',
            'servicio_id': '1',
            'servicio_nombre': 'Corte Tradicional',
            'servicio_duracion': 30,
            'servicio_precio': 5000.0,
            'fecha_ymd': '2030-01-15',
            'hora': '10:00',
            'estado': 'reservado',
            'created_at': '2026-01-01T00:00:00.000Z',
            'canceled_at': null,
          });
        },
      ),
    );
    await raw.close();

    try {
      final db = await ServerDatabase.open(path: path);
      final barberos = await db.listBarbers();
      expect(barberos, hasLength(1));
      expect(barberos.single['id'], ServerDatabase.defaultBarberId);

      final existentes = await db.appointmentsByDate('2030-01-15');
      expect(existentes, hasLength(1));
      expect(existentes.single['barbero_id'], ServerDatabase.defaultBarberId);
      expect(existentes.single['barbero_nombre'], ServerDatabase.defaultBarberName);

      await db.insertAppointment(
        id: 'TRN-PARALELO',
        clienteNombre: 'Cliente Nuevo',
        clienteTelefono: '2610000000',
        servicioId: '1',
        servicioNombre: 'Corte Tradicional',
        servicioDuracion: 30,
        servicioPrecio: 5000.0,
        fechaYMD: '2030-01-15',
        hora: '10:00',
        barberoId: 'BAR-2',
        barberoNombre: 'Barbero 2',
      );
      expect(await db.appointmentsByDate('2030-01-15'), hasLength(2));

      await expectLater(
        db.insertAppointment(
          id: 'TRN-CHOQUE',
          clienteNombre: 'Cliente Choque',
          clienteTelefono: '2610000000',
          servicioId: '1',
          servicioNombre: 'Corte Tradicional',
          servicioDuracion: 30,
          servicioPrecio: 5000.0,
          fechaYMD: '2030-01-15',
          hora: '10:00',
          barberoId: ServerDatabase.defaultBarberId,
          barberoNombre: ServerDatabase.defaultBarberName,
        ),
        throwsA(isA<DatabaseException>()),
      );

      await db.close();
    } finally {
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    }
  });
}
