import 'package:barber_shop/injection_container.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_bloc.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_event.dart';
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

  Widget app(Widget home) {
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
        home: home,
      ),
    );
  }

  testWidgets('la pantalla de reserva del cliente se construye', (
    tester,
  ) async {
    await tester.pumpWidget(app(const ReservaClientePage()));
    await tester.pumpAndSettle();

    expect(find.text('LA NOTA BARBER SHOP'), findsOneWidget);
    expect(find.text('1. ELEGÍ TU SERVICIO'), findsOneWidget);
    expect(find.text('2. FECHA Y HORARIO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la agenda del administrador se construye', (tester) async {
    await tester.pumpWidget(app(const AgendaAdminPage()));
    await tester.pumpAndSettle();

    expect(find.text('Panel Control'), findsOneWidget);
    expect(find.text('AGENDA DE TURNOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el administrador puede abrir el formulario de nuevo turno', (
    tester,
  ) async {
    await tester.pumpWidget(app(const AgendaAdminPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nuevo turno'));
    await tester.pumpAndSettle();

    expect(find.text('Agendar nuevo turno'), findsOneWidget);
    expect(find.text('HORARIO DISPONIBLE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla de servicios del administrador se construye', (
    tester,
  ) async {
    await tester.pumpWidget(app(const ServiciosAdminPage()));
    await tester.pumpAndSettle();

    expect(find.text('Panel Control'), findsOneWidget);
    expect(find.text('SERVICIOS OFRECIDOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la configuración de agenda se construye', (tester) async {
    await tester.pumpWidget(app(const ConfiguracionAgendaPage()));
    await tester.pumpAndSettle();

    expect(find.text('PARÁMETROS DEL LOCAL'), findsOneWidget);
    expect(find.text('GESTIONAR PAUSAS'), findsOneWidget);
    expect(find.byTooltip('Configuración'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla de pausas se construye', (tester) async {
    await tester.pumpWidget(app(const PausasAdminPage()));
    await tester.pumpAndSettle();

    expect(find.text('PAUSAS'), findsOneWidget);
    expect(find.text('AGREGAR PAUSA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el historial de cliente se construye', (tester) async {
    await tester.pumpWidget(app(const HistorialClientePage()));
    await tester.pumpAndSettle();

    expect(find.text('HISTORIAL DE CLIENTE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla de bloqueos se construye', (tester) async {
    await tester.pumpWidget(app(const BloqueosAdminPage()));
    await tester.pumpAndSettle();

    expect(find.text('BLOQUEOS EXCEPCIONALES'), findsOneWidget);
    expect(find.text('Nuevo bloqueo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla de galería del administrador se construye', (
    tester,
  ) async {
    await tester.pumpWidget(app(const GaleriaAdminPage()));
    await tester.pumpAndSettle();

    expect(find.text('GALERÍA DE FOTOS'), findsOneWidget);
    expect(find.text('SUBIR FOTO'), findsOneWidget);
    expect(find.text('No hay fotos en la galería.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla de barberos del administrador se construye', (
    tester,
  ) async {
    await tester.pumpWidget(app(const BarberosAdminPage()));
    await tester.pumpAndSettle();

    expect(find.text('BARBEROS'), findsOneWidget);
    expect(find.text('NUEVO BARBERO'), findsOneWidget);
    expect(find.text('Barbero 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
