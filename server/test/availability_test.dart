import 'package:barber_shop_server/domain/server_availability.dart';
import 'package:test/test.dart';

void main() {
  group('ServerAvailability', () {
    const config = {
      'apertura': '09:00',
      'cierre': '12:00',
      'duracion_bloque_minutos': 30,
    };
    const service30 = {'duracion_minutos': 30};
    const service45 = {'duracion_minutos': 45};
    final ahora = DateTime(2030, 1, 15, 8);

    test('genera bloques disponibles', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        now: ahora,
      );

      expect(slots, ['09:00', '09:30', '10:00', '10:30', '11:00', '11:30']);
    });

    test('respeta la duración del servicio', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service45,
        occupied: const [],
        now: ahora,
      );

      expect(slots, ['09:00', '09:30', '10:00', '10:30', '11:00']);
    });

    test('excluye turnos superpuestos', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: [
          {'hora': '10:00', 'servicio_duracion': 45},
        ],
        now: ahora,
      );

      expect(slots, isNot(contains('10:00')));
      expect(slots, isNot(contains('10:30')));
      expect(slots, contains('09:30'));
      expect(slots, contains('11:00'));
    });

    test('retorna vacío para fechas pasadas', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2029-01-15',
        config: config,
        service: service30,
        occupied: const [],
        now: ahora,
      );

      expect(slots, isEmpty);
    });

    test('omite horarios pasados del día actual', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        now: DateTime(2030, 1, 15, 10, 15),
      );

      expect(slots, ['10:30', '11:00', '11:30']);
    });

    test('omite los horarios que caen dentro de la pausa', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        pausas: const [
          {
            'dias_semana': '2',
            'hora_inicio': '10:00',
            'hora_fin': '11:00',
            'barbero_id': null,
          },
        ],
        now: ahora,
      );

      expect(slots, ['09:00', '09:30', '11:00', '11:30']);
    });

    test('aplica varias pausas y la unión general con la del barbero', () {
      const pausas = [
        {
          'dias_semana': '2',
          'hora_inicio': '10:00',
          'hora_fin': '10:30',
          'barbero_id': null,
        },
        {
          'dias_semana': '2',
          'hora_inicio': '11:00',
          'hora_fin': '11:30',
          'barbero_id': 'BAR-2',
        },
      ];

      final barbero1 = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausas,
        barberoId: 'BAR-1',
        now: ahora,
      );
      expect(barbero1, ['09:00', '09:30', '10:30', '11:00', '11:30']);

      final barbero2 = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausas,
        barberoId: 'BAR-2',
        now: ahora,
      );
      expect(barbero2, ['09:00', '09:30', '10:30', '11:30']);

      final otroDia = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-16',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausas,
        barberoId: 'BAR-2',
        now: ahora,
      );
      expect(otroDia, [
        '09:00',
        '09:30',
        '10:00',
        '10:30',
        '11:00',
        '11:30',
      ]);
    });

    test('aplica pausas por fecha específica, rango y todo el día', () {
      const pausasFechaYBarbero = [
        {
          'id': 'PAU-FECHA',
          'tipo': 'fecha',
          'dias_semana': null,
          'fecha_inicio': '2030-01-16',
          'fecha_fin': '2030-01-16',
          'todo_el_dia': 0,
          'hora_inicio': '10:00',
          'hora_fin': '11:00',
          'barbero_id': 'BAR-2',
        },
      ];
      final fechaPausada = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-16',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausasFechaYBarbero,
        barberoId: 'BAR-2',
        now: ahora,
      );
      expect(fechaPausada, ['09:00', '09:30', '11:00', '11:30']);

      final otroMiercoles = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-23',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausasFechaYBarbero,
        barberoId: 'BAR-2',
        now: ahora,
      );
      expect(otroMiercoles, contains('10:00'));

      final otroBarbero = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-16',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausasFechaYBarbero,
        barberoId: 'BAR-1',
        now: ahora,
      );
      expect(otroBarbero, contains('10:00'));

      const pausaRangoTodoElDia = [
        {
          'id': 'PAU-RANGO',
          'tipo': 'rango',
          'dias_semana': null,
          'fecha_inicio': '2030-01-20',
          'fecha_fin': '2030-01-22',
          'todo_el_dia': 1,
          'hora_inicio': null,
          'hora_fin': null,
          'barbero_id': null,
        },
      ];
      final enRango = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-21',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausaRangoTodoElDia,
        now: ahora,
      );
      expect(enRango, isEmpty);
      final fueraRango = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-23',
        config: config,
        service: service30,
        occupied: const [],
        pausas: pausaRangoTodoElDia,
        now: ahora,
      );
      expect(fueraRango, isNotEmpty);

      const pausaBarberoDiaCompleto = [
        {
          'id': 'PAU-BAR-2-DIA',
          'tipo': 'fecha',
          'dias_semana': null,
          'fecha_inicio': '2030-01-24',
          'fecha_fin': '2030-01-24',
          'todo_el_dia': 1,
          'hora_inicio': null,
          'hora_fin': null,
          'barbero_id': 'BAR-2',
        },
      ];
      expect(
        ServerAvailability.availableSlots(
          fechaYMD: '2030-01-24',
          config: config,
          service: service30,
          occupied: const [],
          pausas: pausaBarberoDiaCompleto,
          barberoId: 'BAR-2',
          now: ahora,
        ),
        isEmpty,
      );
      expect(
        ServerAvailability.availableSlots(
          fechaYMD: '2030-01-24',
          config: config,
          service: service30,
          occupied: const [],
          pausas: pausaBarberoDiaCompleto,
          barberoId: 'BAR-1',
          now: ahora,
        ),
        isNotEmpty,
      );
    });

    test('omite los horarios dentro de un bloqueo por rango', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        bloqueos: const [
          {
            'todo_el_dia': 0,
            'hora_inicio': '10:00',
            'hora_fin': '11:00',
          },
        ],
        now: ahora,
      );

      expect(slots, ['09:00', '09:30', '11:00', '11:30']);
    });

    test('no ofrece horarios con un bloqueo de todo el día', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-15',
        config: config,
        service: service30,
        occupied: const [],
        bloqueos: const [
          {'todo_el_dia': 1},
        ],
        now: ahora,
      );

      expect(slots, isEmpty);
    });

    test('no ofrece horarios en un día no laboral', () {
      final slots = ServerAvailability.availableSlots(
        fechaYMD: '2030-01-12',
        config: const {
          'apertura': '09:00',
          'cierre': '12:00',
          'duracion_bloque_minutos': 30,
          'dias_laborales': '1,2,3,4,5',
        },
        service: service30,
        occupied: const [],
        now: ahora,
      );

      expect(slots, isEmpty);
    });

    test('valida configuración', () {
      expect(
        () => ServerAvailability.validateConfig(
          apertura: '12:00',
          cierre: '09:00',
          duracionBloqueMinutos: 30,
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('valida pausas dentro del horario de atención', () {
      expect(
        () => ServerAvailability.validatePausa(
          apertura: '09:00',
          cierre: '12:00',
          horaInicio: '10:00',
          horaFin: '11:00',
        ),
        returnsNormally,
      );
      expect(
        () => ServerAvailability.validatePausa(
          apertura: '09:00',
          cierre: '12:00',
          horaInicio: '08:00',
          horaFin: '10:00',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => ServerAvailability.validatePausa(
          apertura: '09:00',
          cierre: '12:00',
          horaInicio: '11:00',
          horaFin: '10:00',
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
