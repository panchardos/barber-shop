enum TipoPausa { semanal, fecha, rango }

class Pausa {
  final String id;
  final TipoPausa tipo;
  final Set<int> diasSemana;
  final String? fechaInicio;
  final String? fechaFin;
  final bool todoElDia;
  final String? horaInicio;
  final String? horaFin;
  final String? barberoId;

  const Pausa({
    required this.id,
    this.tipo = TipoPausa.semanal,
    this.diasSemana = const {},
    this.fechaInicio,
    this.fechaFin,
    this.todoElDia = false,
    this.horaInicio,
    this.horaFin,
    this.barberoId,
  });

  bool get esGeneral => barberoId == null;

  bool get esSemanal => tipo == TipoPausa.semanal;

  bool get tieneHorario =>
      !todoElDia && horaInicio != null && horaFin != null;

  bool aplicaA({
    required String fechaYMD,
    required int weekday,
    String? barberoId,
  }) {
    if (this.barberoId != null &&
        (barberoId == null || this.barberoId != barberoId)) {
      return false;
    }

    switch (tipo) {
      case TipoPausa.semanal:
        return diasSemana.contains(weekday);
      case TipoPausa.fecha:
        return fechaInicio == fechaYMD;
      case TipoPausa.rango:
        final inicio = fechaInicio;
        final fin = fechaFin;
        if (inicio == null || fin == null) return false;
        return inicio.compareTo(fechaYMD) <= 0 &&
            fechaYMD.compareTo(fin) <= 0;
    }
  }

  Pausa copyWith({
    String? id,
    TipoPausa? tipo,
    Set<int>? diasSemana,
    String? fechaInicio,
    String? fechaFin,
    bool? todoElDia,
    String? horaInicio,
    String? horaFin,
    String? barberoId,
    bool limpiarBarbero = false,
    bool limpiarFechas = false,
    bool limpiarHorario = false,
  }) {
    return Pausa(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      diasSemana: diasSemana ?? this.diasSemana,
      fechaInicio: limpiarFechas ? null : (fechaInicio ?? this.fechaInicio),
      fechaFin: limpiarFechas ? null : (fechaFin ?? this.fechaFin),
      todoElDia: todoElDia ?? this.todoElDia,
      horaInicio: limpiarHorario ? null : (horaInicio ?? this.horaInicio),
      horaFin: limpiarHorario ? null : (horaFin ?? this.horaFin),
      barberoId: limpiarBarbero ? null : (barberoId ?? this.barberoId),
    );
  }
}
