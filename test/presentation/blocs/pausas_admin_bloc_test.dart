import 'package:barber_shop/application/use_cases/crear_pausa.dart';
import 'package:barber_shop/application/use_cases/eliminar_pausa.dart';
import 'package:barber_shop/application/use_cases/obtener_barberos_activos.dart';
import 'package:barber_shop/application/use_cases/obtener_pausas.dart';
import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/presentation/blocs/pausas_admin/pausas_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/pausas_admin/pausas_admin_event.dart';
import 'package:barber_shop/presentation/blocs/pausas_admin/pausas_admin_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/test_entities.dart';

void main() {
  group('PausasAdminBloc', () {
    late FakePausaRepository pausas;
    late FakeConfiguracionRepository configuracion;
    late FakeBarberoRepository barberos;

    setUp(() {
      pausas = FakePausaRepository();
      configuracion = FakeConfiguracionRepository();
      barberos = FakeBarberoRepository();
    });

    PausasAdminBloc crearBloc() {
      return PausasAdminBloc(
        ObtenerPausasUseCase(pausas),
        CrearPausaUseCase(pausas, configuracion),
        EliminarPausaUseCase(pausas),
        ObtenerBarberosActivosUseCase(barberos),
      );
    }

    blocTest<PausasAdminBloc, PausasAdminState>(
      'carga las pausas y los barberos',
      build: () {
        pausas.pausas.add(crearPausa());
        return crearBloc();
      },
      act: (bloc) => bloc.add(const PausasAdminCargadas()),
      expect: () => [
        isA<PausasAdminLoading>(),
        isA<PausasAdminLoaded>()
            .having((state) => state.pausas, 'pausas', hasLength(1))
            .having((state) => state.barberos, 'barberos', hasLength(1)),
      ],
    );

    blocTest<PausasAdminBloc, PausasAdminState>(
      'agrega una pausa y recarga',
      build: crearBloc,
      seed: () => const PausasAdminLoaded(pausas: []),
      act: (bloc) => bloc.add(
        const PausaAgregada(
          diasSemana: {2, 4},
          horaInicio: '13:00',
          horaFin: '14:00',
        ),
      ),
      expect: () => [
        isA<PausasAdminLoaded>().having(
          (state) => state.guardando,
          'guardando',
          true,
        ),
        isA<PausasAdminLoaded>()
            .having((state) => state.pausas, 'pausas', hasLength(1))
            .having((state) => state.successMessage, 'success', isNotNull),
      ],
    );

    blocTest<PausasAdminBloc, PausasAdminState>(
      'elimina una pausa y recarga',
      build: () {
        pausas.pausas.add(crearPausa());
        return crearBloc();
      },
      seed: () => PausasAdminLoaded(pausas: [crearPausa()]),
      act: (bloc) => bloc.add(const PausaEliminada('PAU-1')),
      expect: () => [
        isA<PausasAdminLoaded>().having(
          (state) => state.eliminando,
          'eliminando',
          true,
        ),
        isA<PausasAdminLoaded>()
            .having((state) => state.pausas, 'pausas', isEmpty)
            .having((state) => state.successMessage, 'success', isNotNull),
      ],
    );

    blocTest<PausasAdminBloc, PausasAdminState>(
      'agrega una pausa por rango y todo el día',
      build: crearBloc,
      seed: () => const PausasAdminLoaded(pausas: []),
      act: (bloc) => bloc.add(
        const PausaAgregada(
          tipo: TipoPausa.rango,
          fechaInicio: '2030-01-20',
          fechaFin: '2030-01-25',
          todoElDia: true,
        ),
      ),
      expect: () => [
        isA<PausasAdminLoaded>().having(
          (state) => state.guardando,
          'guardando',
          true,
        ),
        isA<PausasAdminLoaded>()
            .having((state) => state.pausas, 'pausas', hasLength(1))
            .having(
              (state) => state.pausas.single.tipo,
              'tipo',
              TipoPausa.rango,
            )
            .having(
              (state) => state.pausas.single.todoElDia,
              'todoElDia',
              isTrue,
            ),
      ],
    );

    blocTest<PausasAdminBloc, PausasAdminState>(
      'informa error cuando la pausa es inválida',
      build: crearBloc,
      seed: () => const PausasAdminLoaded(pausas: []),
      act: (bloc) => bloc.add(
        const PausaAgregada(
          diasSemana: {},
          horaInicio: '13:00',
          horaFin: '14:00',
        ),
      ),
      expect: () => [
        isA<PausasAdminLoaded>().having(
          (state) => state.guardando,
          'guardando',
          true,
        ),
        isA<PausasAdminLoaded>().having(
          (state) => state.errorMessage,
          'error',
          isNotNull,
        ),
      ],
    );
  });
}
