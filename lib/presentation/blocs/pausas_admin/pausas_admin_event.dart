import '../../../domain/entities/pausa.dart';

sealed class PausasAdminEvent {
  const PausasAdminEvent();
}

final class PausasAdminCargadas extends PausasAdminEvent {
  const PausasAdminCargadas();
}

final class PausaAgregada extends PausasAdminEvent {
  final TipoPausa tipo;
  final Set<int> diasSemana;
  final String? fechaInicio;
  final String? fechaFin;
  final bool todoElDia;
  final String? horaInicio;
  final String? horaFin;
  final String? barberoId;

  const PausaAgregada({
    this.tipo = TipoPausa.semanal,
    this.diasSemana = const {},
    this.fechaInicio,
    this.fechaFin,
    this.todoElDia = false,
    this.horaInicio,
    this.horaFin,
    this.barberoId,
  });
}

final class PausaEliminada extends PausasAdminEvent {
  final String id;

  const PausaEliminada(this.id);
}

final class PausasAdminMensajeLimpiado extends PausasAdminEvent {
  const PausasAdminMensajeLimpiado();
}
