import 'package:barber_shop/application/use_cases/eliminar_foto_galeria.dart';
import 'package:barber_shop/application/use_cases/obtener_galeria.dart';
import 'package:barber_shop/application/use_cases/reordenar_galeria.dart';
import 'package:barber_shop/application/use_cases/subir_foto_galeria.dart';
import 'package:barber_shop/domain/entities/foto_galeria.dart';
import 'package:barber_shop/presentation/blocs/galeria/galeria_bloc.dart';
import 'package:barber_shop/presentation/blocs/galeria/galeria_event.dart';
import 'package:barber_shop/presentation/widgets/galeria_publica_seccion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  Widget app(GaleriaBloc bloc) {
    return BlocProvider.value(
      value: bloc,
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: GaleriaPublicaSeccion()),
        ),
      ),
    );
  }

  GaleriaBloc crearBloc(FakeGaleriaRepository repository) {
    return GaleriaBloc(
      ObtenerGaleriaUseCase(repository),
      SubirFotoGaleriaUseCase(repository),
      EliminarFotoGaleriaUseCase(repository),
      ReordenarGaleriaUseCase(repository),
    );
  }

  testWidgets('muestra la grilla y el placeholder cuando no hay imagen', (
    tester,
  ) async {
    final repository = FakeGaleriaRepository()
      ..fotos.addAll(
        const [
          FotoGaleria(id: 'GAL-1', imagenUrl: '', orden: 0),
          FotoGaleria(id: 'GAL-2', imagenUrl: '', orden: 1),
        ],
      );
    final bloc = crearBloc(repository);

    await tester.pumpWidget(app(bloc));
    bloc.add(const GaleriaCargada());
    await tester.pump();
    await tester.pump();

    expect(find.text('NUESTRO TRABAJO'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('galeria-publica-GAL-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('galeria-publica-GAL-2')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.image_outlined), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    bloc.close();
  });

  testWidgets('oculta la sección cuando no hay fotos', (tester) async {
    final repository = FakeGaleriaRepository();
    final bloc = crearBloc(repository);

    await tester.pumpWidget(app(bloc));
    bloc.add(const GaleriaCargada());
    await tester.pump();
    await tester.pump();

    expect(find.text('NUESTRO TRABAJO'), findsNothing);
    expect(tester.takeException(), isNull);

    bloc.close();
  });

  testWidgets('muestra error y reintento cuando falla la carga', (
    tester,
  ) async {
    final repository = FakeGaleriaRepository()..failOnFindAll = true;
    final bloc = crearBloc(repository);

    await tester.pumpWidget(app(bloc));
    bloc.add(const GaleriaCargada());
    await tester.pump();
    await tester.pump();

    expect(find.text('NUESTRO TRABAJO'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(tester.takeException(), isNull);

    bloc.close();
  });

  testWidgets(
    'abre la foto ampliada, no cierra al tocar la imagen y cierra al tocar afuera',
    (tester) async {
      final repository = FakeGaleriaRepository()
        ..fotos.add(
          const FotoGaleria(id: 'GAL-1', imagenUrl: '', orden: 0),
        );
      final bloc = crearBloc(repository);

      await tester.pumpWidget(app(bloc));
      bloc.add(const GaleriaCargada());
      await tester.pump();
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('galeria-publica-GAL-1')));
      await tester.pumpAndSettle();

      final pantalla = tester.getSize(find.byType(MaterialApp));
      final imagen = find.byKey(
        const ValueKey('foto-galeria-lightbox-imagen'),
      );
      expect(find.byKey(const ValueKey('foto-galeria-lightbox')), findsOne);
      expect(imagen, findsOneWidget);

      final rect = tester.getRect(imagen);
      expect(rect.height, lessThanOrEqualTo(pantalla.height * 0.8));
      expect(rect.top, greaterThanOrEqualTo(pantalla.height * 0.1));
      expect(rect.bottom, lessThanOrEqualTo(pantalla.height * 0.9));

      await tester.tapAt(tester.getCenter(imagen));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('foto-galeria-lightbox')), findsOne);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('foto-galeria-lightbox')), findsNothing);
      expect(find.text('NUESTRO TRABAJO'), findsOneWidget);
      expect(tester.takeException(), isNull);

      bloc.close();
    },
  );
}
