class ConfiguracionAgenda {
  static const Set<int> diasLaboralesPorDefecto = {
    1,
    2,
    3,
    4,
    5,
    6,
    7,
  };

  final String apertura;
  final String cierre;
  final int duracionBloqueMinutos;
  final Set<int> diasLaborales;

  const ConfiguracionAgenda({
    required this.apertura,
    required this.cierre,
    required this.duracionBloqueMinutos,
    this.diasLaborales = diasLaboralesPorDefecto,
  });

  bool esDiaLaboral(int weekday) => diasLaborales.contains(weekday);

  factory ConfiguracionAgenda.defaults() {
    return const ConfiguracionAgenda(
      apertura: '09:00',
      cierre: '20:00',
      duracionBloqueMinutos: 30,
    );
  }

  ConfiguracionAgenda copyWith({
    String? apertura,
    String? cierre,
    int? duracionBloqueMinutos,
    Set<int>? diasLaborales,
  }) {
    return ConfiguracionAgenda(
      apertura: apertura ?? this.apertura,
      cierre: cierre ?? this.cierre,
      duracionBloqueMinutos:
          duracionBloqueMinutos ?? this.duracionBloqueMinutos,
      diasLaborales: diasLaborales ?? this.diasLaborales,
    );
  }
}
