import 'package:barber_shop/application/use_cases/cerrar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/iniciar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/observar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/verificar_sesion_admin.dart';
import 'package:barber_shop/domain/entities/sesion_usuario.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_bloc.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_event.dart';
import 'package:barber_shop/presentation/pages/admin_gate.dart';
import 'package:barber_shop/presentation/widgets/admin_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_repositories.dart';

void main() {
  AuthBloc crearBlocBarbero(FakeAuthRepository repository) {
    repository
      ..autenticado = true
      ..rol = RolUsuario.barbero
      ..barberoId = 'BAR-2'
      ..nombre = 'Barbero Dos';
    return AuthBloc(
      IniciarSesionAdminUseCase(repository),
      CerrarSesionAdminUseCase(repository),
      VerificarSesionAdminUseCase(repository),
      ObservarSesionAdminUseCase(repository),
    )..add(const AuthIniciado());
  }

  testWidgets('un barbero no accede a secciones solo-admin', (tester) async {
    final bloc = crearBlocBarbero(FakeAuthRepository());
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: AdminGate(
            soloAdmin: true,
            child: Scaffold(body: Text('Zona solo admin')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No tenés permisos para esta sección.'), findsOneWidget);
    expect(find.text('Zona solo admin'), findsNothing);
    expect(tester.takeException(), isNull);

    bloc.close();
  });

  testWidgets('el panel del barbero oculta secciones de administración', (
    tester,
  ) async {
    final bloc = crearBlocBarbero(FakeAuthRepository());
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: AdminScaffold(
            selected: AdminSection.agenda,
            body: Scaffold(body: Text('Mi agenda')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Configuración'), findsNothing);
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();

    expect(find.text('Agenda'), findsOneWidget);
    expect(find.text('Pausas'), findsOneWidget);
    expect(find.text('Servicios'), findsNothing);
    expect(find.text('Galería'), findsNothing);
    expect(find.text('Configuración'), findsNothing);
    expect(find.text('Historial'), findsNothing);
    expect(find.text('Bloqueos'), findsNothing);
    expect(find.text('Barberos'), findsNothing);
    expect(find.text('Cerrar sesión'), findsOneWidget);
    expect(tester.takeException(), isNull);

    bloc.close();
  });
}
