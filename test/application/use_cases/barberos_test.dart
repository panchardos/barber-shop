import 'package:barber_shop/application/use_cases/actualizar_barbero.dart';
import 'package:barber_shop/application/use_cases/agendar_turno.dart';
import 'package:barber_shop/application/use_cases/crear_barbero.dart';
import 'package:barber_shop/application/use_cases/obtener_barberos_activos.dart';
import 'package:barber_shop/application/use_cases/obtener_horarios_disponibles.dart';
import 'package:barber_shop/application/use_cases/obtener_todos_barberos.dart';
import 'package:barber_shop/domain/entities/barbero.dart';
import 'package:barber_shop/domain/entities/cliente.dart';
import 'package:barber_shop/domain/entities/configuracion_agenda.dart';
import 'package:barber_shop/domain/entities/servicio.dart';
import 'package:barber_shop/domain/entities/turno.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:barber_shop/domain/services/disponibilidad_horaria_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  group('Barberos y agendas paralelas', () {
    const fecha = '2030-01-15';
    final ahora = DateTime(2030, 1, 15, 8);
    const servicio = Servicio(
      id: '1',
      nombre: 'Corte',
      duracionMinutos: 30,
      precio: 5000,
    );
    const barbero1 = Barbero(
      id: 'BAR-1',
      nombre: 'Barbero 1',
      usuario: 'barbero1',
      activo: true,
    );
    const barbero2 = Barbero(
      id: 'BAR-2',
      nombre: 'Barbero 2',
      usuario: 'barbero2',
      activo: true,
    );

    late FakeTurnoRepository turnos;
    late FakeConfiguracionRepository config;
    late FakeBarberoRepository barberos;
    late FakeBloqueoRepository bloqueos;
    late ObtenerHorariosDisponiblesUseCase horarios;
    late AgendarTurnoUseCase agendar;

    setUp(() {
      config = FakeConfiguracionRepository()
        ..configuracion = const ConfiguracionAgenda(
          apertura: '09:00',
          cierre: '12:00',
          duracionBloqueMinutos: 30,
        );
      barberos = FakeBarberoRepository(barberos: [barbero1, barbero2]);
      bloqueos = FakeBloqueoRepository();
      turnos = FakeTurnoRepository(
        turnos: [
          Turno(
            id: 'TRN-OCUPADO',
            cliente: Cliente(nombre: 'Ocupado', telefono: '2600000000'),
            servicio: servicio,
            fechaYMD: fecha,
            hora: '10:00',
            barberoId: 'BAR-1',
            barberoNombre: 'Barbero 1',
          ),
        ],
      );
      const disponibilidad = DisponibilidadHorariaService();
      horarios = ObtenerHorariosDisponiblesUseCase(
        turnos,
        config,
        disponibilidad,
        bloqueos,
        barberos,
      );
      agendar = AgendarTurnoUseCase(
        turnos,
        config,
        disponibilidad,
        bloqueos,
        barberos,
      );
    });

    test('calcula disponibilidad por barbero y para cualquiera', () async {
      final deBarbero1 = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
        barberoId: 'BAR-1',
      );
      expect(deBarbero1, isNot(contains('10:00')));
      expect(deBarbero1, ['09:00', '09:30', '10:30', '11:00', '11:30']);

      final deBarbero2 = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
        barberoId: 'BAR-2',
      );
      expect(deBarbero2, contains('10:00'));
      expect(deBarbero2, [
        '09:00',
        '09:30',
        '10:00',
        '10:30',
        '11:00',
        '11:30',
      ]);

      final cualquiera = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
      );
      expect(cualquiera, contains('10:00'));
    });

    test('agendar con cualquiera elige un barbero libre', () async {
      final id = await agendar.execute(
        nombreCliente: 'Ana',
        telefonoCliente: '2611234567',
        servicioSeleccionado: servicio,
        fechaYMD: fecha,
        hora: '10:00',
      );

      final guardado = turnos.turnos.firstWhere((turno) => turno.id == id);
      expect(guardado.barberoId, 'BAR-2');
      expect(guardado.barberoNombre, 'Barbero 2');

      await expectLater(
        agendar.execute(
          nombreCliente: 'Ana',
          telefonoCliente: '2611234567',
          servicioSeleccionado: servicio,
          fechaYMD: fecha,
          hora: '10:00',
          barberoId: 'BAR-2',
        ),
        throwsA(isA<HorarioNoDisponibleException>()),
      );

      final id2 = await agendar.execute(
        nombreCliente: 'Ana',
        telefonoCliente: '2611234567',
        servicioSeleccionado: servicio,
        fechaYMD: fecha,
        hora: '11:00',
        barberoId: 'BAR-1',
      );
      final guardado2 = turnos.turnos.firstWhere((turno) => turno.id == id2);
      expect(guardado2.barberoId, 'BAR-1');
    });

    test('crear, listar y actualizar barberos valida datos', () async {
      final crear = CrearBarberoUseCase(barberos);
      final actualizar = ActualizarBarberoUseCase(barberos);
      final obtenerTodos = ObtenerTodosBarberosUseCase(barberos);
      final obtenerActivos = ObtenerBarberosActivosUseCase(barberos);

      await expectLater(
        crear.execute(nombre: '', usuario: 'barbero3', password: 'clave'),
        throwsA(isA<BarberoInvalidoException>()),
      );
      await expectLater(
        crear.execute(nombre: 'Barbero 3', usuario: 'barbero3', password: ''),
        throwsA(isA<BarberoInvalidoException>()),
      );

      await crear.execute(
        nombre: 'Barbero 3',
        usuario: 'barbero3',
        password: 'clave',
      );
      final todos = await obtenerTodos.execute();
      final creado = todos.firstWhere((b) => b.usuario == 'barbero3');
      expect(creado.activo, isTrue);

      await actualizar.execute(
        id: creado.id,
        nombre: 'Barbero 3 editado',
        usuario: 'barbero3',
        activo: false,
      );
      final actualizado = (await obtenerTodos.execute()).firstWhere(
        (b) => b.id == creado.id,
      );
      expect(actualizado.nombre, 'Barbero 3 editado');
      expect(actualizado.activo, isFalse);
      expect(
        (await obtenerActivos.execute()).any((b) => b.id == creado.id),
        isFalse,
      );
    });
  });
}
