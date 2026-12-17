import 'package:barber_shop/application/use_cases/actualizar_barbero.dart';
import 'package:barber_shop/application/use_cases/actualizar_precio_servicio.dart';
import 'package:barber_shop/application/use_cases/agendar_turno.dart';
import 'package:barber_shop/application/use_cases/crear_barbero.dart';
import 'package:barber_shop/application/use_cases/obtener_barberos_activos.dart';
import 'package:barber_shop/application/use_cases/obtener_todos_barberos.dart';
import 'package:barber_shop/application/use_cases/cancelar_turno.dart';
import 'package:barber_shop/application/use_cases/configurar_agenda.dart';
import 'package:barber_shop/application/use_cases/crear_servicio.dart';
import 'package:barber_shop/application/use_cases/obtener_catalogo_servicios.dart';
import 'package:barber_shop/application/use_cases/obtener_historial_cliente.dart';
import 'package:barber_shop/application/use_cases/obtener_horarios_disponibles.dart';
import 'package:barber_shop/application/use_cases/obtener_turnos_por_dia.dart';
import 'package:barber_shop/application/use_cases/cerrar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/crear_bloqueo.dart';
import 'package:barber_shop/application/use_cases/crear_pausa.dart';
import 'package:barber_shop/application/use_cases/eliminar_bloqueo.dart';
import 'package:barber_shop/application/use_cases/eliminar_pausa.dart';
import 'package:barber_shop/application/use_cases/eliminar_foto_galeria.dart';
import 'package:barber_shop/application/use_cases/iniciar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/observar_sesion_admin.dart';
import 'package:barber_shop/application/use_cases/obtener_bloqueos_por_dia.dart';
import 'package:barber_shop/application/use_cases/obtener_configuracion_agenda.dart';
import 'package:barber_shop/application/use_cases/obtener_galeria.dart';
import 'package:barber_shop/application/use_cases/obtener_pausas.dart';
import 'package:barber_shop/application/use_cases/reordenar_galeria.dart';
import 'package:barber_shop/application/use_cases/subir_foto_galeria.dart';
import 'package:barber_shop/application/use_cases/verificar_sesion_admin.dart';
import 'package:barber_shop/domain/ports/auth_repository.dart';
import 'package:barber_shop/domain/ports/barbero_repository.dart';
import 'package:barber_shop/domain/ports/bloqueo_repository.dart';
import 'package:barber_shop/domain/ports/configuracion_repository.dart';
import 'package:barber_shop/domain/ports/galeria_repository.dart';
import 'package:barber_shop/domain/ports/pausa_repository.dart';
import 'package:barber_shop/domain/ports/servicio_repository.dart';
import 'package:barber_shop/domain/ports/turno_repository.dart';
import 'package:barber_shop/infrastructure/adapters/allow_all_auth_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_barbero_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_bloqueo_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_configuracion_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_galeria_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_pausa_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_servicio_adapter.dart';
import 'package:barber_shop/infrastructure/adapters/in_memory_turno_adapter.dart';
import 'package:barber_shop/domain/services/disponibilidad_horaria_service.dart';
import 'package:barber_shop/injection_container.dart';
import 'package:barber_shop/presentation/blocs/agenda_admin/agenda_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/auth/auth_bloc.dart';
import 'package:barber_shop/presentation/blocs/barberos_admin/barberos_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/bloqueos_admin/bloqueos_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/configuracion_agenda/configuracion_agenda_bloc.dart';
import 'package:barber_shop/presentation/blocs/galeria/galeria_bloc.dart';
import 'package:barber_shop/presentation/blocs/historial_cliente/historial_cliente_bloc.dart';
import 'package:barber_shop/presentation/blocs/pausas_admin/pausas_admin_bloc.dart';
import 'package:barber_shop/presentation/blocs/reserva/reserva_bloc.dart';
import 'package:barber_shop/presentation/blocs/servicios_admin/servicios_admin_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await initDependencies(mode: StorageMode.memory);
  });

  tearDownAll(() async {
    await getIt.reset();
  });

  test('registra adaptadores in-memory y resuelve los casos de uso', () {
    expect(getIt<TurnoRepository>(), isA<InMemoryTurnoAdapter>());
    expect(getIt<ServicioRepository>(), isA<InMemoryServicioAdapter>());
    expect(
      getIt<ConfiguracionRepository>(),
      isA<InMemoryConfiguracionAdapter>(),
    );
    expect(getIt<AuthRepository>(), isA<AllowAllAuthAdapter>());
    expect(getIt<BarberoRepository>(), isA<InMemoryBarberoAdapter>());
    expect(getIt<BloqueoRepository>(), isA<InMemoryBloqueoAdapter>());
    expect(getIt<PausaRepository>(), isA<InMemoryPausaAdapter>());
    expect(getIt<GaleriaRepository>(), isA<InMemoryGaleriaAdapter>());
    expect(getIt<CrearBloqueoUseCase>(), isA<CrearBloqueoUseCase>());
    expect(getIt<EliminarBloqueoUseCase>(), isA<EliminarBloqueoUseCase>());
    expect(getIt<CrearPausaUseCase>(), isA<CrearPausaUseCase>());
    expect(getIt<EliminarPausaUseCase>(), isA<EliminarPausaUseCase>());
    expect(getIt<ObtenerPausasUseCase>(), isA<ObtenerPausasUseCase>());
    expect(
      getIt<ObtenerBloqueosPorDiaUseCase>(),
      isA<ObtenerBloqueosPorDiaUseCase>(),
    );
    expect(
      getIt<ObtenerConfiguracionAgendaUseCase>(),
      isA<ObtenerConfiguracionAgendaUseCase>(),
    );
    expect(
      getIt<IniciarSesionAdminUseCase>(),
      isA<IniciarSesionAdminUseCase>(),
    );
    expect(getIt<CerrarSesionAdminUseCase>(), isA<CerrarSesionAdminUseCase>());
    expect(
      getIt<VerificarSesionAdminUseCase>(),
      isA<VerificarSesionAdminUseCase>(),
    );
    expect(
      getIt<ObservarSesionAdminUseCase>(),
      isA<ObservarSesionAdminUseCase>(),
    );

    expect(getIt<AgendarTurnoUseCase>(), isA<AgendarTurnoUseCase>());
    expect(
      getIt<ObtenerTurnosPorDiaUseCase>(),
      isA<ObtenerTurnosPorDiaUseCase>(),
    );
    expect(getIt<CancelarTurnoUseCase>(), isA<CancelarTurnoUseCase>());
    expect(
      getIt<ActualizarPrecioServicioUseCase>(),
      isA<ActualizarPrecioServicioUseCase>(),
    );
    expect(
      getIt<ObtenerCatalogoServiciosUseCase>(),
      isA<ObtenerCatalogoServiciosUseCase>(),
    );
    expect(
      getIt<ObtenerHistorialClienteUseCase>(),
      isA<ObtenerHistorialClienteUseCase>(),
    );
    expect(getIt<ConfigurarAgendaUseCase>(), isA<ConfigurarAgendaUseCase>());
    expect(
      getIt<DisponibilidadHorariaService>(),
      isA<DisponibilidadHorariaService>(),
    );
    expect(
      getIt<ObtenerHorariosDisponiblesUseCase>(),
      isA<ObtenerHorariosDisponiblesUseCase>(),
    );
    expect(getIt<CrearServicioUseCase>(), isA<CrearServicioUseCase>());
    expect(getIt<ObtenerGaleriaUseCase>(), isA<ObtenerGaleriaUseCase>());
    expect(getIt<SubirFotoGaleriaUseCase>(), isA<SubirFotoGaleriaUseCase>());
    expect(
      getIt<EliminarFotoGaleriaUseCase>(),
      isA<EliminarFotoGaleriaUseCase>(),
    );
    expect(
      getIt<ReordenarGaleriaUseCase>(),
      isA<ReordenarGaleriaUseCase>(),
    );
    expect(
      getIt<ObtenerBarberosActivosUseCase>(),
      isA<ObtenerBarberosActivosUseCase>(),
    );
    expect(
      getIt<ObtenerTodosBarberosUseCase>(),
      isA<ObtenerTodosBarberosUseCase>(),
    );
    expect(getIt<CrearBarberoUseCase>(), isA<CrearBarberoUseCase>());
    expect(
      getIt<ActualizarBarberoUseCase>(),
      isA<ActualizarBarberoUseCase>(),
    );
  });

  test('registra los BLoCs como factories', () async {
    final reserva1 = getIt<ReservaBloc>();
    final reserva2 = getIt<ReservaBloc>();
    expect(reserva1, isA<ReservaBloc>());
    expect(reserva1, isNot(same(reserva2)));

    final agenda1 = getIt<AgendaAdminBloc>();
    final agenda2 = getIt<AgendaAdminBloc>();
    expect(agenda1, isNot(same(agenda2)));

    final servicios1 = getIt<ServiciosAdminBloc>();
    final servicios2 = getIt<ServiciosAdminBloc>();
    expect(servicios1, isNot(same(servicios2)));

    final configuracion1 = getIt<ConfiguracionAgendaBloc>();
    final configuracion2 = getIt<ConfiguracionAgendaBloc>();
    expect(configuracion1, isNot(same(configuracion2)));

    final pausas1 = getIt<PausasAdminBloc>();
    final pausas2 = getIt<PausasAdminBloc>();
    expect(pausas1, isNot(same(pausas2)));

    final auth1 = getIt<AuthBloc>();
    final auth2 = getIt<AuthBloc>();
    expect(auth1, isNot(same(auth2)));

    final bloqueos1 = getIt<BloqueosAdminBloc>();
    final bloqueos2 = getIt<BloqueosAdminBloc>();
    expect(bloqueos1, isNot(same(bloqueos2)));

    final historial1 = getIt<HistorialClienteBloc>();
    final historial2 = getIt<HistorialClienteBloc>();
    expect(historial1, isNot(same(historial2)));

    final galeria1 = getIt<GaleriaBloc>();
    final galeria2 = getIt<GaleriaBloc>();
    expect(galeria1, isNot(same(galeria2)));

    final barberos1 = getIt<BarberosAdminBloc>();
    final barberos2 = getIt<BarberosAdminBloc>();
    expect(barberos1, isNot(same(barberos2)));

    await Future.wait([
      reserva1.close(),
      reserva2.close(),
      agenda1.close(),
      agenda2.close(),
      servicios1.close(),
      servicios2.close(),
      configuracion1.close(),
      configuracion2.close(),
      pausas1.close(),
      pausas2.close(),
      historial1.close(),
      historial2.close(),
      auth1.close(),
      auth2.close(),
      bloqueos1.close(),
      bloqueos2.close(),
      galeria1.close(),
      galeria2.close(),
      barberos1.close(),
      barberos2.close(),
    ]);
  });
}
