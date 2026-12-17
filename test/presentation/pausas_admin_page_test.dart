import 'package:barber_shop/application/use_cases/cerrar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/iniciar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/observar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/verificar_sesion_admin.dart';
import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/domain/entities/sesion_usuario.dart';
import 'package:barber_shop/domain/ports/pausa_repository.dart';
import 'package:barber_shop/injection_container.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_bloc.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_event.dart';
import 'package:barber_shop/presentation/pages/pausas_admin_page.dart';
import 'package:barber_shop/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_repositories.dart';

void main() {
  setUp(() async {
    await initDependencies(mode: StorageMode.memory);
  });

  tearDown(() async {
    await getIt.reset();
  });

  AuthBloc crearBlocBarbero(FakeAuthRepository repository) {
    repository
      ..autenticado = true
      ..rol = RolUsuario.barbero
      ..barberoId = 'BAR-1'
      ..nombre = 'Nico';
    return AuthBloc(
      IniciarSesionAdminUseCase(repository),
      CerrarSesionAdminUseCase(repository),
      VerificarSesionAdminUseCase(repository),
      ObservarSesionAdminUseCase(repository),
    )..add(const AuthIniciado());
  }

  Widget app(AuthBloc authBloc) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const PausasAdminPage(),
      ),
    );
  }

  testWidgets(
    'un barbero solo ve y gestiona sus propias pausas y rango oculta horarios',
    (tester) async {
      final pausas = getIt<PausaRepository>();
      await pausas.save(
        const Pausa(
          id: 'PAU-PROPIA',
          tipo: TipoPausa.semanal,
          diasSemana: {1},
          horaInicio: '10:00',
          horaFin: '11:00',
          barberoId: 'BAR-1',
        ),
      );
      await pausas.save(
        const Pausa(
          id: 'PAU-AJENA',
          tipo: TipoPausa.semanal,
          diasSemana: {2},
          horaInicio: '12:00',
          horaFin: '13:00',
          barberoId: 'BAR-2',
        ),
      );
      await pausas.save(
        const Pausa(
          id: 'PAU-GENERAL',
          tipo: TipoPausa.semanal,
          diasSemana: {3},
          horaInicio: '15:00',
          horaFin: '16:00',
        ),
      );

      final authBloc = crearBlocBarbero(FakeAuthRepository());
      await tester.pumpWidget(app(authBloc));
      await tester.pumpAndSettle();

      expect(find.text('PAUSAS'), findsOneWidget);
      expect(find.text('10:00 a 11:00'), findsOneWidget);
      expect(find.text('12:00 a 13:00'), findsNothing);
      expect(find.text('15:00 a 16:00'), findsNothing);

      await tester.tap(find.text('AGREGAR PAUSA'));
      await tester.pumpAndSettle();

      expect(find.text('Nueva pausa'), findsOneWidget);
      expect(find.text('Nico'), findsOneWidget);
      expect(find.text('General (todos los barberos)'), findsNothing);
      expect(find.text('Todo el día'), findsOneWidget);
      expect(find.text('Inicio (HH:MM)'), findsOneWidget);

      await tester.tap(find.text('Semanal (días de la semana)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rango de fechas').last);
      await tester.pumpAndSettle();

      expect(find.text('Inicio (HH:MM)'), findsNothing);
      expect(find.text('Fin (HH:MM)'), findsNothing);
      expect(find.text('Todo el día'), findsNothing);
      expect(find.textContaining('Desde:'), findsOneWidget);
      expect(find.textContaining('Hasta:'), findsOneWidget);
      expect(tester.takeException(), isNull);

      authBloc.close();
    },
  );
}
