import 'package:barber_shop/injection_container.dart';
import 'package:barber_shop/presentation/app_routes.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_bloc.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_event.dart';
import 'package:barber_shop/presentation/pages/admin_gate.dart';
import 'package:barber_shop/presentation/pages/agenda_admin_page.dart';
import 'package:barber_shop/presentation/pages/barberos_admin_page.dart';
import 'package:barber_shop/presentation/pages/bloqueos_admin_page.dart';
import 'package:barber_shop/presentation/pages/configuracion_agenda_page.dart';
import 'package:barber_shop/presentation/pages/galeria_admin_page.dart';
import 'package:barber_shop/presentation/pages/historial_cliente_page.dart';
import 'package:barber_shop/presentation/pages/pausas_admin_page.dart';
import 'package:barber_shop/presentation/pages/reserva_cliente_page.dart';
import 'package:barber_shop/presentation/pages/servicios_admin_page.dart';
import 'package:barber_shop/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await initDependencies(mode: StorageMode.memory);
  });

  tearDownAll(() async {
    await getIt.reset();
  });

  Widget app() {
    return BlocProvider<AuthBloc>(
      create: (_) => getIt<AuthBloc>()..add(const AuthIniciado()),
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: AppRoutes.reserva,
        routes: {
          AppRoutes.reserva: (_) => const ReservaClientePage(),
          AppRoutes.admin: (_) => const AdminGate(child: AgendaAdminPage()),
          AppRoutes.adminServicios: (_) =>
              const AdminGate(soloAdmin: true, child: ServiciosAdminPage()),
          AppRoutes.adminConfiguracion: (_) => const AdminGate(
            soloAdmin: true,
            child: ConfiguracionAgendaPage(),
          ),
          AppRoutes.adminPausas: (_) => const AdminGate(
            child: PausasAdminPage(),
          ),
          AppRoutes.adminHistorial: (_) => const AdminGate(
            soloAdmin: true,
            child: HistorialClientePage(),
          ),
          AppRoutes.adminBloqueos: (_) => const AdminGate(
            soloAdmin: true,
            child: BloqueosAdminPage(),
          ),
          AppRoutes.adminGaleria: (_) =>
              const AdminGate(soloAdmin: true, child: GaleriaAdminPage()),
          AppRoutes.adminBarberos: (_) =>
              const AdminGate(soloAdmin: true, child: BarberosAdminPage()),
        },
      ),
    );
  }

  testWidgets('el cliente puede entrar al panel administrador', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Panel administrador'));
    await tester.pumpAndSettle();

    expect(find.text('Panel Control'), findsOneWidget);
    expect(find.text('AGENDA DE TURNOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el menú del admin navega a pausas', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Panel administrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausas'));
    await tester.pumpAndSettle();

    expect(find.text('PAUSAS'), findsOneWidget);
    expect(find.text('AGREGAR PAUSA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el menú del admin navega a servicios', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Panel administrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Servicios'));
    await tester.pumpAndSettle();

    expect(find.text('SERVICIOS OFRECIDOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el menú del admin navega a galería', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Panel administrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();

    expect(find.text('GALERÍA DE FOTOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el menú del admin navega a barberos', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Panel administrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barberos'));
    await tester.pumpAndSettle();

    expect(find.text('BARBEROS'), findsOneWidget);
    expect(find.text('NUEVO BARBERO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el administrador puede volver al sitio del cliente', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Panel administrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(ListView),
      ),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver al sitio'));
    await tester.pumpAndSettle();

    expect(find.text('LA NOTA BARBER SHOP'), findsOneWidget);
    expect(find.text('Panel Control'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
