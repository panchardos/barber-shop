import 'dart:typed_data';

import 'package:barber_shop/application/use_cases/eliminar_foto_galeria.dart';
import 'package:barber_shop/application/use_cases/obtener_galeria.dart';
import 'package:barber_shop/application/use_cases/reordenar_galeria.dart';
import 'package:barber_shop/application/use_cases/subir_foto_galeria.dart';
import 'package:barber_shop/domain/entities/foto_galeria.dart';
import 'package:barber_shop/presentation/blocs/galeria/galeria_bloc.dart';
import 'package:barber_shop/presentation/blocs/galeria/galeria_event.dart';
import 'package:barber_shop/presentation/blocs/galeria/galeria_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  group('GaleriaBloc', () {
    late FakeGaleriaRepository repository;

    setUp(() {
      repository = FakeGaleriaRepository();
    });

    GaleriaBloc crearBloc() {
      return GaleriaBloc(
        ObtenerGaleriaUseCase(repository),
        SubirFotoGaleriaUseCase(repository),
        EliminarFotoGaleriaUseCase(repository),
        ReordenarGaleriaUseCase(repository),
      );
    }

    List<FotoGaleria> fotosDePrueba() {
      return [
        const FotoGaleria(
          id: 'GAL-1',
          imagenUrl: 'http://demo.test/api/gallery/GAL-1/image',
          orden: 0,
        ),
        const FotoGaleria(
          id: 'GAL-2',
          imagenUrl: 'http://demo.test/api/gallery/GAL-2/image',
          orden: 1,
        ),
      ];
    }

    blocTest<GaleriaBloc, GaleriaState>(
      'carga la galería',
      build: () {
        repository.fotos.addAll(fotosDePrueba());
        return crearBloc();
      },
      act: (bloc) => bloc.add(const GaleriaCargada()),
      expect: () => [
        isA<GaleriaLoading>(),
        isA<GaleriaLoaded>().having((s) => s.fotos.length, 'fotos', 2),
      ],
    );

    blocTest<GaleriaBloc, GaleriaState>(
      'informa error al cargar la galería',
      build: () {
        repository.failOnFindAll = true;
        return crearBloc();
      },
      act: (bloc) => bloc.add(const GaleriaCargada()),
      expect: () => [isA<GaleriaLoading>(), isA<GaleriaError>()],
    );

    blocTest<GaleriaBloc, GaleriaState>(
      'sube una foto, recarga y avisa',
      build: crearBloc,
      seed: () => const GaleriaLoaded(fotos: []),
      act: (bloc) => bloc.add(
        GaleriaFotoSubida(
          bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
          contentType: 'image/png',
        ),
      ),
      expect: () => [
        isA<GaleriaLoaded>().having((s) => s.guardando, 'guardando', isTrue),
        isA<GaleriaLoaded>()
            .having((s) => s.fotos.length, 'fotos', 1)
            .having(
              (s) => s.successMessage,
              'successMessage',
              'Foto subida correctamente.',
            ),
      ],
    );

    blocTest<GaleriaBloc, GaleriaState>(
      'rechaza superar el máximo de fotos',
      build: crearBloc,
      seed: () => GaleriaLoaded(
        fotos: List.generate(
          SubirFotoGaleriaUseCase.maxFotos,
          (i) => FotoGaleria(
            id: 'GAL-$i',
            imagenUrl: 'http://demo.test/api/gallery/GAL-$i/image',
            orden: i,
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        GaleriaFotoSubida(
          bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
          contentType: 'image/png',
        ),
      ),
      expect: () => [
        isA<GaleriaLoaded>().having(
          (s) => s.errorMessage,
          'errorMessage',
          contains('12'),
        ),
      ],
      verify: (_) {
        expect(repository.fotos, isEmpty);
      },
    );

    blocTest<GaleriaBloc, GaleriaState>(
      'elimina una foto y recarga',
      build: () {
        repository.fotos.addAll(fotosDePrueba());
        return crearBloc();
      },
      seed: () => GaleriaLoaded(fotos: fotosDePrueba()),
      act: (bloc) => bloc.add(const GaleriaFotoEliminada('GAL-1')),
      expect: () => [
        isA<GaleriaLoaded>().having((s) => s.guardando, 'guardando', isTrue),
        isA<GaleriaLoaded>()
            .having((s) => s.fotos.map((f) => f.id).toList(), 'ids', ['GAL-2'])
            .having(
              (s) => s.successMessage,
              'successMessage',
              'Foto eliminada correctamente.',
            ),
      ],
    );

    blocTest<GaleriaBloc, GaleriaState>(
      'mueve una foto y persiste el nuevo orden',
      build: () {
        repository.fotos.addAll(fotosDePrueba());
        return crearBloc();
      },
      seed: () => GaleriaLoaded(fotos: fotosDePrueba()),
      act: (bloc) => bloc.add(
        const GaleriaFotoMovida(id: 'GAL-2', direccion: -1),
      ),
      expect: () => [
        isA<GaleriaLoaded>().having((s) => s.guardando, 'guardando', isTrue),
        isA<GaleriaLoaded>().having(
          (s) => s.fotos.map((f) => f.id).toList(),
          'ids',
          ['GAL-2', 'GAL-1'],
        ),
      ],
    );

    blocTest<GaleriaBloc, GaleriaState>(
      'informa error al subir una foto',
      build: () {
        repository.failOnSubir = true;
        return crearBloc();
      },
      seed: () => const GaleriaLoaded(fotos: []),
      act: (bloc) => bloc.add(
        GaleriaFotoSubida(
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
          contentType: 'image/jpeg',
        ),
      ),
      expect: () => [
        isA<GaleriaLoaded>().having((s) => s.guardando, 'guardando', isTrue),
        isA<GaleriaLoaded>()
            .having((s) => s.guardando, 'guardando', isFalse)
            .having((s) => s.errorMessage, 'errorMessage', isNotNull),
      ],
    );
  });
}
