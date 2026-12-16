import 'package:barber_shop/application/use_cases/actualizar_barbero.dart';
import 'package:barber_shop/application/use_cases/crear_barbero.dart';
import 'package:barber_shop/application/use_cases/obtener_todos_barberos.dart';
import 'package:barber_shop/presentation/blocs/barberos_admin/barberos_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/barberos_admin/barberos_admin_event.dart';
import 'package:barber_shop/presentation/blocs/barberos_admin/barberos_admin_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  group('BarberosAdminBloc', () {
    late FakeBarberoRepository repository;

    setUp(() {
      repository = FakeBarberoRepository();
    });

    BarberosAdminBloc crearBloc() {
      return BarberosAdminBloc(
        ObtenerTodosBarberosUseCase(repository),
        CrearBarberoUseCase(repository),
        ActualizarBarberoUseCase(repository),
      );
    }

    blocTest<BarberosAdminBloc, BarberosAdminState>(
      'carga los barberos',
      build: crearBloc,
      act: (bloc) => bloc.add(const BarberosAdminCargados()),
      expect: () => [
        isA<BarberosAdminLoading>(),
        isA<BarberosAdminLoaded>().having(
          (state) => state.barberos.length,
          'barberos',
          1,
        ),
      ],
    );

    blocTest<BarberosAdminBloc, BarberosAdminState>(
      'crea un barbero y recarga la lista',
      build: crearBloc,
      act: (bloc) => bloc.add(
        const BarberoAgregado(
          nombre: 'Barbero Dos',
          usuario: 'barbero2',
          password: 'clave',
        ),
      ),
      expect: () => [
        isA<BarberosAdminLoaded>().having((s) => s.guardando, 'guardando', true),
        isA<BarberosAdminLoaded>()
            .having((s) => s.barberos.length, 'barberos', 2)
            .having(
              (s) => s.successMessage,
              'successMessage',
              'Barbero creado correctamente.',
            ),
      ],
    );

    blocTest<BarberosAdminBloc, BarberosAdminState>(
      'actualiza y desactiva un barbero',
      build: crearBloc,
      act: (bloc) => bloc.add(
        const BarberoActualizado(
          id: 'BAR-1',
          nombre: 'Barbero 1 editado',
          usuario: 'barbero1',
          activo: false,
        ),
      ),
      expect: () => [
        isA<BarberosAdminLoaded>().having((s) => s.guardando, 'guardando', true),
        isA<BarberosAdminLoaded>()
            .having((s) => s.barberos.single.nombre, 'nombre', 'Barbero 1 editado')
            .having((s) => s.barberos.single.activo, 'activo', false)
            .having(
              (s) => s.successMessage,
              'successMessage',
              'Barbero actualizado correctamente.',
            ),
      ],
    );

    blocTest<BarberosAdminBloc, BarberosAdminState>(
      'informa error al crear un barbero duplicado',
      build: crearBloc,
      act: (bloc) => bloc.add(
        const BarberoAgregado(
          nombre: 'Duplicado',
          usuario: 'barbero1',
          password: 'clave',
        ),
      ),
      expect: () => [
        isA<BarberosAdminLoaded>().having((s) => s.guardando, 'guardando', true),
        isA<BarberosAdminLoaded>()
            .having((s) => s.guardando, 'guardando', false)
            .having((s) => s.errorMessage, 'errorMessage', isNotNull),
      ],
    );
  });
}
