import 'package:barber_shop/domain/entities/cliente.dart';
import 'package:barber_shop/domain/entities/configuracion_agenda.dart';
import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/domain/entities/servicio.dart';
import 'package:barber_shop/domain/entities/turno.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:barber_shop/domain/services/disponibilidad_horaria_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DisponibilidadHorariaService', () {
    const service = DisponibilidadHorariaService();
    const fecha = '2030-01-15';
    final ahora = DateTime(2030, 1, 15, 8);

    final configuracion = const ConfiguracionAgenda(
      apertura: '09:00',
      cierre: '12:00',
      duracionBloqueMinutos: 30,
    );

    final servicio30 = Servicio(
      id: '1',
      nombre: 'Corte',
      duracionMinutos: 30,
      precio: 5000,
    );

    final servicio45 = Servicio(
      id: '2',
      nombre: 'Corte + Barba',
      duracionMinutos: 45,
      precio: 7500,
    );

    Turno turno({required String hora, required int duracion}) {
      return Turno(
        id: 'TRN-$hora',
        cliente: Cliente(nombre: 'Cliente', telefono: '2611234567'),
        servicio: Servicio(
          id: 'x',
          nombre: 'Servicio',
          duracionMinutos: duracion,
          precio: 1000,
        ),
        fechaYMD: fecha,
        hora: hora,
      );
    }

    test('genera todos los bloques disponibles', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        ahora: ahora,
      );

      expect(horarios, ['09:00', '09:30', '10:00', '10:30', '11:00', '11:30']);
    });

    test('no ofrece bloques donde el servicio no entra antes del cierre', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio45,
        turnosDelDia: const [],
        ahora: ahora,
      );

      expect(horarios, ['09:00', '09:30', '10:00', '10:30', '11:00']);
    });

    test('omite el bloque de un turno ocupado', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: [turno(hora: '10:00', duracion: 30)],
        ahora: ahora,
      );

      expect(horarios, isNot(contains('10:00')));
      expect(horarios, contains('09:30'));
      expect(horarios, contains('10:30'));
    });

    test('omite bloques superpuestos por duración', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: [turno(hora: '10:00', duracion: 45)],
        ahora: ahora,
      );

      expect(horarios, isNot(contains('10:00')));
      expect(horarios, isNot(contains('10:30')));
      expect(horarios, contains('09:30'));
      expect(horarios, contains('11:00'));
    });

    test('omite los turnos que caen dentro de la pausa', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [
          Pausa(
            id: 'PAU-1',
            diasSemana: {2},
            horaInicio: '10:00',
            horaFin: '11:00',
          ),
        ],
        ahora: ahora,
      );

      expect(horarios, ['09:00', '09:30', '11:00', '11:30']);
    });

    test('aplica varias pausas el mismo día', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [
          Pausa(
            id: 'PAU-1',
            diasSemana: {2},
            horaInicio: '10:00',
            horaFin: '11:00',
          ),
          Pausa(
            id: 'PAU-2',
            diasSemana: {2},
            horaInicio: '11:30',
            horaFin: '12:00',
          ),
        ],
        ahora: ahora,
      );

      expect(horarios, ['09:00', '09:30', '11:00']);
    });

    test('ignora pausas de otros días de la semana', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [
          Pausa(
            id: 'PAU-1',
            diasSemana: {3},
            horaInicio: '09:00',
            horaFin: '12:00',
          ),
        ],
        ahora: ahora,
      );

      expect(horarios, [
        '09:00',
        '09:30',
        '10:00',
        '10:30',
        '11:00',
        '11:30',
      ]);
    });

    test('aplica la unión de pausa general y pausa del barbero', () {
      const pausas = [
        Pausa(
          id: 'PAU-GENERAL',
          diasSemana: {2},
          horaInicio: '10:00',
          horaFin: '10:30',
        ),
        Pausa(
          id: 'PAU-BAR-2',
          diasSemana: {2},
          horaInicio: '11:00',
          horaFin: '11:30',
          barberoId: 'BAR-2',
        ),
      ];

      final deBarbero1 = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: pausas,
        barberoId: 'BAR-1',
        ahora: ahora,
      );
      expect(deBarbero1, ['09:00', '09:30', '10:30', '11:00', '11:30']);

      final deBarbero2 = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: pausas,
        barberoId: 'BAR-2',
        ahora: ahora,
      );
      expect(deBarbero2, ['09:00', '09:30', '10:30', '11:30']);
    });

    test('aplica una pausa de fecha específica solo a ese día', () {
      const pausa = Pausa(
        id: 'PAU-FECHA',
        tipo: TipoPausa.fecha,
        fechaInicio: '2030-01-16',
        fechaFin: '2030-01-16',
        horaInicio: '10:00',
        horaFin: '11:00',
      );

      final otroMiercoles = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-23',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [pausa],
        ahora: ahora,
      );
      expect(otroMiercoles, [
        '09:00',
        '09:30',
        '10:00',
        '10:30',
        '11:00',
        '11:30',
      ]);

      final miercolesPausado = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-16',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [pausa],
        ahora: ahora,
      );
      expect(miercolesPausado, ['09:00', '09:30', '11:00', '11:30']);
    });

    test('aplica una pausa de rango de fechas inclusive', () {
      const pausa = Pausa(
        id: 'PAU-RANGO',
        tipo: TipoPausa.rango,
        fechaInicio: '2030-01-16',
        fechaFin: '2030-01-18',
        horaInicio: '10:00',
        horaFin: '11:00',
      );

      final antes = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-15',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [pausa],
        ahora: ahora,
      );
      expect(antes, contains('10:00'));

      for (final fechaRango in ['2030-01-16', '2030-01-17', '2030-01-18']) {
        final horarios = service.calcularHorariosDisponibles(
          fechaYMD: fechaRango,
          configuracion: configuracion,
          servicio: servicio30,
          turnosDelDia: const [],
          pausas: const [pausa],
          ahora: ahora,
        );
        expect(horarios, isNot(contains('10:00')));
        expect(horarios, contains('11:00'));
      }

      final despues = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-19',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [pausa],
        ahora: ahora,
      );
      expect(despues, contains('10:00'));
    });

    test('una pausa de todo el día bloquea el día completo', () {
      const general = Pausa(
        id: 'PAU-TODO-DIA',
        tipo: TipoPausa.fecha,
        fechaInicio: '2030-01-16',
        fechaFin: '2030-01-16',
        todoElDia: true,
      );

      final bloqueado = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-16',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [general],
        ahora: ahora,
      );
      expect(bloqueado, isEmpty);

      final otroDia = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-17',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [general],
        ahora: ahora,
      );
      expect(otroDia, isNotEmpty);

      const porBarbero = Pausa(
        id: 'PAU-BAR-2-TODO-DIA',
        tipo: TipoPausa.fecha,
        fechaInicio: '2030-01-16',
        fechaFin: '2030-01-16',
        todoElDia: true,
        barberoId: 'BAR-2',
      );
      final barbero2 = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-16',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [porBarbero],
        barberoId: 'BAR-2',
        ahora: ahora,
      );
      expect(barbero2, isEmpty);
      final barbero1 = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-16',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        pausas: const [porBarbero],
        barberoId: 'BAR-1',
        ahora: ahora,
      );
      expect(barbero1, isNotEmpty);
    });

    test('rechaza una pausa fuera del horario de atención', () {
      expect(
        () => service.calcularHorariosDisponibles(
          fechaYMD: fecha,
          configuracion: configuracion,
          servicio: servicio30,
          turnosDelDia: const [],
          pausas: const [
            Pausa(
              id: 'PAU-1',
              diasSemana: {2},
              horaInicio: '08:00',
              horaFin: '10:00',
            ),
          ],
          ahora: ahora,
        ),
        throwsA(isA<PausaInvalidaException>()),
      );
    });

    test('no ofrece horarios en un día no laboral', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: '2030-01-12',
        configuracion: const ConfiguracionAgenda(
          apertura: '09:00',
          cierre: '12:00',
          duracionBloqueMinutos: 30,
          diasLaborales: {1, 2, 3, 4, 5},
        ),
        servicio: servicio30,
        turnosDelDia: const [],
        ahora: ahora,
      );

      expect(horarios, isEmpty);
    });

    test('retorna vacío para fechas pasadas', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: '2029-01-15',
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        ahora: ahora,
      );

      expect(horarios, isEmpty);
    });

    test('omite horarios pasados si la fecha es hoy', () {
      final horarios = service.calcularHorariosDisponibles(
        fechaYMD: fecha,
        configuracion: configuracion,
        servicio: servicio30,
        turnosDelDia: const [],
        ahora: DateTime(2030, 1, 15, 10, 15),
      );

      expect(horarios, ['10:30', '11:00', '11:30']);
    });

    test('rechaza una configuración inválida', () {
      expect(
        () => service.calcularHorariosDisponibles(
          fechaYMD: fecha,
          configuracion: const ConfiguracionAgenda(
            apertura: '12:00',
            cierre: '09:00',
            duracionBloqueMinutos: 30,
          ),
          servicio: servicio30,
          turnosDelDia: const [],
          ahora: ahora,
        ),
        throwsA(isA<ConfiguracionInvalidaException>()),
      );
    });

    test('estaDisponible verifica un horario puntual', () {
      expect(
        service.estaDisponible(
          fechaYMD: fecha,
          hora: '10:30',
          configuracion: configuracion,
          servicio: servicio30,
          turnosDelDia: const [],
          ahora: ahora,
        ),
        isTrue,
      );
      expect(
        service.estaDisponible(
          fechaYMD: fecha,
          hora: '08:30',
          configuracion: configuracion,
          servicio: servicio30,
          turnosDelDia: const [],
          ahora: ahora,
        ),
        isFalse,
      );
    });
  });
}
