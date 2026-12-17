import 'package:barber_shop/application/use_cases/agendar_turno.dart';
import 'package:barber_shop/application/use_cases/crear_pausa.dart';
import 'package:barber_shop/application/use_cases/eliminar_pausa.dart';
import 'package:barber_shop/application/use_cases/obtener_horarios_disponibles.dart';
import 'package:barber_shop/application/use_cases/obtener_pausas.dart';
import 'package:barber_shop/domain/entities/barbero.dart';
import 'package:barber_shop/domain/entities/configuracion_agenda.dart';
import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/domain/entities/servicio.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:barber_shop/domain/services/disponibilidad_horaria_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/test_entities.dart';

void main() {
  group('Pausas', () {
    late FakePausaRepository pausas;
    late FakeConfiguracionRepository configuracion;
    late CrearPausaUseCase crear;
    late EliminarPausaUseCase eliminar;
    late ObtenerPausasUseCase obtener;

    setUp(() {
      pausas = FakePausaRepository();
      configuracion = FakeConfiguracionRepository()
        ..configuracion = const ConfiguracionAgenda(
          apertura: '09:00',
          cierre: '20:00',
          duracionBloqueMinutos: 30,
        );
      crear = CrearPausaUseCase(pausas, configuracion);
      eliminar = EliminarPausaUseCase(pausas);
      obtener = ObtenerPausasUseCase(pausas);
    });

    test('crea y lista una pausa general', () async {
      final id = await crear.execute(
        diasSemana: {1, 3, 5},
        horaInicio: '13:00',
        horaFin: '14:00',
      );

      final lista = await obtener.execute();
      expect(lista, hasLength(1));
      expect(lista.single.id, id);
      expect(lista.single.diasSemana, {1, 3, 5});
      expect(lista.single.horaInicio, '13:00');
      expect(lista.single.horaFin, '14:00');
      expect(lista.single.esGeneral, isTrue);
    });

    test('crea una pausa para un barbero', () async {
      await crear.execute(
        diasSemana: {6},
        horaInicio: '10:00',
        horaFin: '11:00',
        barberoId: ' BAR-2 ',
      );

      final lista = await obtener.execute();
      expect(lista.single.barberoId, 'BAR-2');
      expect(lista.single.esGeneral, isFalse);
    });

    test('valida días, formato y rango dentro del horario', () async {
      await expectLater(
        crear.execute(diasSemana: {}, horaInicio: '13:00', horaFin: '14:00'),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          diasSemana: {8},
          horaInicio: '13:00',
          horaFin: '14:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          diasSemana: {1},
          horaInicio: '25:00',
          horaFin: '14:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          diasSemana: {1},
          horaInicio: '14:00',
          horaFin: '13:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          diasSemana: {1},
          horaInicio: '08:00',
          horaFin: '10:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          diasSemana: {1},
          horaInicio: '19:00',
          horaFin: '21:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
    });

    test('crea pausas por fecha específica, rango y todo el día', () async {
      await crear.execute(
        tipo: TipoPausa.fecha,
        fechaInicio: '2030-01-16',
        horaInicio: '10:00',
        horaFin: '11:00',
        barberoId: 'BAR-2',
      );
      await crear.execute(
        tipo: TipoPausa.rango,
        fechaInicio: '2030-01-20',
        fechaFin: '2030-01-25',
        todoElDia: true,
      );

      final lista = await obtener.execute();
      expect(lista, hasLength(2));
      final porFecha = lista.firstWhere((p) => p.tipo == TipoPausa.fecha);
      expect(porFecha.diasSemana, isEmpty);
      expect(porFecha.fechaInicio, '2030-01-16');
      expect(porFecha.fechaFin, '2030-01-16');
      expect(porFecha.barberoId, 'BAR-2');
      expect(porFecha.todoElDia, isFalse);
      expect(porFecha.horaInicio, '10:00');

      final porRango = lista.firstWhere((p) => p.tipo == TipoPausa.rango);
      expect(porRango.fechaInicio, '2030-01-20');
      expect(porRango.fechaFin, '2030-01-25');
      expect(porRango.todoElDia, isTrue);
      expect(porRango.horaInicio, isNull);
      expect(porRango.horaFin, isNull);
    });

    test('valida fechas y rangos de pausas', () async {
      await expectLater(
        crear.execute(
          tipo: TipoPausa.fecha,
          fechaInicio: '2030-02-30',
          horaInicio: '10:00',
          horaFin: '11:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          tipo: TipoPausa.fecha,
          horaInicio: '10:00',
          horaFin: '11:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          tipo: TipoPausa.rango,
          fechaInicio: '2030-01-20',
          fechaFin: '2030-01-19',
          horaInicio: '10:00',
          horaFin: '11:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          tipo: TipoPausa.rango,
          fechaInicio: '2030-01-20',
          horaInicio: '10:00',
          horaFin: '11:00',
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        crear.execute(
          tipo: TipoPausa.fecha,
          fechaInicio: '2030-01-16',
          todoElDia: false,
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
    });

    test('una pausa de fecha específica no afecta otros miércoles', () async {
      pausas.pausas.add(
        const Pausa(
          id: 'PAU-FECHA',
          tipo: TipoPausa.fecha,
          fechaInicio: '2030-01-16',
          fechaFin: '2030-01-16',
          horaInicio: '10:00',
          horaFin: '11:00',
        ),
      );
      const fecha = '2030-01-15';
      final ahora = DateTime(2030, 1, 15, 8);
      const servicio = Servicio(
        id: '1',
        nombre: 'Corte',
        duracionMinutos: 30,
        precio: 5000,
      );
      final horarios = ObtenerHorariosDisponiblesUseCase(
        FakeTurnoRepository(),
        configuracion,
        const DisponibilidadHorariaService(),
        FakeBloqueoRepository(),
        FakeBarberoRepository(),
        pausas,
      );

      final pausado = await horarios.execute(
        fechaYMD: '2030-01-16',
        servicio: servicio,
        ahora: ahora,
      );
      expect(pausado, isNot(contains('10:00')));

      final libre = await horarios.execute(
        fechaYMD: '2030-01-23',
        servicio: servicio,
        ahora: ahora,
      );
      expect(libre, contains('10:00'));

      final fechaBase = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
      );
      expect(fechaBase, contains('10:00'));
    });

    test('elimina una pausa existente', () async {
      pausas.pausas.add(crearPausa());

      await eliminar.execute('PAU-1');
      expect(await obtener.execute(), isEmpty);

      await expectLater(
        eliminar.execute(''),
        throwsA(isA<PausaInvalidaException>()),
      );
      await expectLater(
        eliminar.execute('PAU-404'),
        throwsA(isA<PausaNotFoundException>()),
      );
    });

    test('disponibilidad y agendado aplican la unión general y por barbero',
        () async {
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
      final turnos = FakeTurnoRepository();
      final barberos = FakeBarberoRepository(barberos: [barbero1, barbero2]);
      final config = FakeConfiguracionRepository()
        ..configuracion = const ConfiguracionAgenda(
          apertura: '09:00',
          cierre: '12:00',
          duracionBloqueMinutos: 30,
        );
      final repoPausas = FakePausaRepository(
        pausas: const [
          Pausa(
            id: 'PAU-GENERAL',
            diasSemana: {2},
            horaInicio: '10:00',
            horaFin: '10:30',
          ),
          Pausa(
            id: 'PAU-BAR-2',
            diasSemana: {2},
            horaInicio: '11:00',
            horaFin: '11:30',
            barberoId: 'BAR-2',
          ),
        ],
      );
      const disponibilidad = DisponibilidadHorariaService();
      final horarios = ObtenerHorariosDisponiblesUseCase(
        turnos,
        config,
        disponibilidad,
        FakeBloqueoRepository(),
        barberos,
        repoPausas,
      );
      final agendar = AgendarTurnoUseCase(
        turnos,
        config,
        disponibilidad,
        FakeBloqueoRepository(),
        barberos,
        repoPausas,
      );

      final deBarbero1 = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
        barberoId: 'BAR-1',
      );
      expect(deBarbero1, ['09:00', '09:30', '10:30', '11:00', '11:30']);

      final deBarbero2 = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
        barberoId: 'BAR-2',
      );
      expect(deBarbero2, ['09:00', '09:30', '10:30', '11:30']);

      final cualquiera = await horarios.execute(
        fechaYMD: fecha,
        servicio: servicio,
        ahora: ahora,
      );
      expect(cualquiera, isNot(contains('10:00')));
      expect(cualquiera, contains('11:00'));

      await expectLater(
        agendar.execute(
          nombreCliente: 'Ana',
          telefonoCliente: '2611234567',
          servicioSeleccionado: servicio,
          fechaYMD: fecha,
          hora: '11:00',
          barberoId: 'BAR-2',
        ),
        throwsA(isA<HorarioNoDisponibleException>()),
      );

      final id = await agendar.execute(
        nombreCliente: 'Ana',
        telefonoCliente: '2611234567',
        servicioSeleccionado: servicio,
        fechaYMD: fecha,
        hora: '11:00',
      );
      final guardado = turnos.turnos.firstWhere((turno) => turno.id == id);
      expect(guardado.barberoId, 'BAR-1');
    });
  });
}
