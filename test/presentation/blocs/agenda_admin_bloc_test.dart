import 'package:barber_shop/application/use_cases/cancelar_turno.dart';
import 'package:barber_shop/application/use_cases/obtener_todos_barberos.dart';
import 'package:barber_shop/application/use_cases/obtener_turnos_por_dia.dart';
import 'package:barber_shop/domain/entities/barbero.dart';
import 'package:barber_shop/domain/entities/turno.dart';
import 'package:barber_shop/presentation/blocs/agenda_admin/agenda_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/agenda_admin/agenda_admin_event.dart';
import 'package:barber_shop/presentation/blocs/agenda_admin/agenda_admin_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/test_entities.dart';

void main() {
  group('AgendaAdminBloc', () {
    late FakeTurnoRepository repository;

    final fecha = DateTime(2030, 1, 15);

    setUp(() {
      repository = FakeTurnoRepository();
    });

    AgendaAdminBloc crearBloc({FakeBarberoRepository? barberos}) {
      return AgendaAdminBloc(
        ObtenerTurnosPorDiaUseCase(repository),
        CancelarTurnoUseCase(repository),
        barberos == null ? null : ObtenerTodosBarberosUseCase(barberos),
      );
    }

    AgendaAdminLoaded estadoCargado({List<Turno>? turnos}) {
      return AgendaAdminLoaded(turnos: turnos ?? const [], fecha: fecha);
    }

    blocTest<AgendaAdminBloc, AgendaAdminState>(
      'carga la agenda de una fecha',
      build: crearBloc,
      act: (bloc) => bloc.add(AgendaAdminCargada(fecha: fecha)),
      expect: () => [
        isA<AgendaAdminLoading>(),
        isA<AgendaAdminLoaded>()
            .having((state) => state.turnos, 'turnos', isEmpty)
            .having((state) => state.fecha, 'fecha', fecha),
      ],
    );

    blocTest<AgendaAdminBloc, AgendaAdminState>(
      'carga los turnos de la nueva fecha seleccionada',
      build: () {
        repository.turnos.add(crearTurno(id: 'TRN-2', fechaYMD: '2030-01-16'));
        return crearBloc();
      },
      seed: estadoCargado,
      act: (bloc) =>
          bloc.add(AgendaAdminFechaSeleccionada(DateTime(2030, 1, 16))),
      expect: () => [
        isA<AgendaAdminLoaded>().having(
          (state) => state.cargando,
          'cargando',
          true,
        ),
        isA<AgendaAdminLoaded>()
            .having((state) => state.turnos, 'turnos', hasLength(1))
            .having((state) => state.fecha, 'fecha', DateTime(2030, 1, 16)),
      ],
    );

    blocTest<AgendaAdminBloc, AgendaAdminState>(
      'cancela un turno y recarga la agenda',
      build: () {
        repository.turnos.add(crearTurno());
        return crearBloc();
      },
      seed: () => estadoCargado(turnos: [crearTurno()]),
      act: (bloc) => bloc.add(AgendaAdminTurnoCancelado(crearTurno())),
      expect: () => [
        isA<AgendaAdminLoaded>().having(
          (state) => state.cancelando,
          'cancelando',
          true,
        ),
        isA<AgendaAdminLoaded>()
            .having((state) => state.turnos, 'turnos', isEmpty)
            .having((state) => state.successMessage, 'success', isNotNull),
      ],
    );

    blocTest<AgendaAdminBloc, AgendaAdminState>(
      'informa error al cancelar',
      build: () {
        repository
          ..turnos.add(crearTurno())
          ..failOnCancelar = true;
        return crearBloc();
      },
      seed: () => estadoCargado(turnos: [crearTurno()]),
      act: (bloc) => bloc.add(AgendaAdminTurnoCancelado(crearTurno())),
      expect: () => [
        isA<AgendaAdminLoaded>().having(
          (state) => state.cancelando,
          'cancelando',
          true,
        ),
        isA<AgendaAdminLoaded>().having(
          (state) => state.errorMessage,
          'error',
          isNotNull,
        ),
      ],
    );

    blocTest<AgendaAdminBloc, AgendaAdminState>(
      'limpia los mensajes de la agenda',
      build: crearBloc,
      seed: () => AgendaAdminLoaded(
        turnos: const [],
        fecha: fecha,
        successMessage: 'Turno cancelado',
        errorMessage: 'Error previo',
      ),
      act: (bloc) => bloc.add(const AgendaAdminMensajeLimpiado()),
      expect: () => [
        isA<AgendaAdminLoaded>()
            .having((state) => state.successMessage, 'success', isNull)
            .having((state) => state.errorMessage, 'error', isNull),
      ],
    );

    test('carga barberos para el admin y filtra la agenda', () async {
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
      final barberos = FakeBarberoRepository(barberos: [barbero1, barbero2]);
      final turno1 = crearTurno(id: 'TRN-1', hora: '10:00')
          .copyWith(barberoId: 'BAR-1', barberoNombre: 'Barbero 1');
      final turno2 = crearTurno(id: 'TRN-2', hora: '10:00')
          .copyWith(barberoId: 'BAR-2', barberoNombre: 'Barbero 2');
      repository.turnos.addAll([turno1, turno2]);
      final bloc = crearBloc(barberos: barberos);

      bloc.add(AgendaAdminCargada(fecha: fecha));
      await bloc.stream.firstWhere((state) => state is AgendaAdminLoaded);
      var loaded = bloc.state as AgendaAdminLoaded;
      expect(loaded.barberos, hasLength(2));
      expect(loaded.turnos, hasLength(2));

      bloc.add(const AgendaAdminFiltroBarberoSeleccionado('BAR-2'));
      await bloc.stream.firstWhere(
        (state) =>
            state is AgendaAdminLoaded &&
            !state.cargando &&
            state.barberoFiltro == 'BAR-2',
      );
      loaded = bloc.state as AgendaAdminLoaded;
      expect(loaded.turnos, hasLength(1));
      expect(loaded.turnos.single.id, 'TRN-2');

      bloc.close();
    });
  });
}
