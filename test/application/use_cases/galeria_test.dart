import 'dart:typed_data';

import 'package:barber_shop/application/use_cases/eliminar_foto_galeria.dart';
import 'package:barber_shop/application/use_cases/obtener_galeria.dart';
import 'package:barber_shop/application/use_cases/reordenar_galeria.dart';
import 'package:barber_shop/application/use_cases/subir_foto_galeria.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  group('Galería', () {
    late FakeGaleriaRepository repository;
    late ObtenerGaleriaUseCase obtener;
    late SubirFotoGaleriaUseCase subir;
    late EliminarFotoGaleriaUseCase eliminar;
    late ReordenarGaleriaUseCase reordenar;

    setUp(() {
      repository = FakeGaleriaRepository();
      obtener = ObtenerGaleriaUseCase(repository);
      subir = SubirFotoGaleriaUseCase(repository);
      eliminar = EliminarFotoGaleriaUseCase(repository);
      reordenar = ReordenarGaleriaUseCase(repository);
    });

    test('sube, lista, reordena y elimina fotos', () async {
      final bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
      await subir.execute(bytes: bytes, contentType: 'image/png');
      await subir.execute(bytes: bytes, contentType: 'image/jpeg');

      final fotos = await obtener.execute();
      expect(fotos.map((foto) => foto.id), ['GAL-1', 'GAL-2']);

      await reordenar.execute(['GAL-2', 'GAL-1']);
      final reordenadas = await obtener.execute();
      expect(reordenadas.map((foto) => foto.id), ['GAL-2', 'GAL-1']);

      await eliminar.execute('GAL-2');
      expect(
        (await obtener.execute()).map((foto) => foto.id),
        ['GAL-1'],
      );
    });

    test(
      'rechaza imágenes vacías, formato inválido o excedidas de tamaño',
      () async {
        await expectLater(
          subir.execute(bytes: Uint8List(0), contentType: 'image/png'),
          throwsA(isA<GaleriaInvalidaException>()),
        );
        await expectLater(
          subir.execute(
            bytes: Uint8List.fromList([1, 2, 3]),
            contentType: 'image/gif',
          ),
          throwsA(isA<GaleriaInvalidaException>()),
        );
        await expectLater(
          subir.execute(
            bytes: Uint8List(SubirFotoGaleriaUseCase.maxBytes + 1),
            contentType: 'image/jpeg',
          ),
          throwsA(isA<GaleriaInvalidaException>()),
        );

        expect(repository.fotos, isEmpty);
      },
    );
  });
}
