import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:barber_shop/infrastructure/adapters/shared_preferences_pausa_adapter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late SharedPreferencesPausaAdapter adapter;

  setUp(() async {
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    adapter = SharedPreferencesPausaAdapter(preferences);
  });

  group('SharedPreferencesPausaAdapter', () {
    test('guarda, lista y elimina pausas', () async {
      await adapter.save(
        const Pausa(
          id: 'PAU-2',
          diasSemana: {6, 4},
          horaInicio: '15:00',
          horaFin: '16:00',
          barberoId: 'BAR-2',
        ),
      );
      await adapter.save(
        const Pausa(
          id: 'PAU-1',
          diasSemana: {1, 2, 3, 4, 5},
          horaInicio: '13:00',
          horaFin: '14:00',
        ),
      );

      final pausas = await adapter.findAll();
      expect(pausas, hasLength(2));
      expect(pausas.first.id, 'PAU-1');
      expect(pausas.first.diasSemana, {1, 2, 3, 4, 5});
      expect(pausas.first.esGeneral, isTrue);
      expect(pausas.last.id, 'PAU-2');
      expect(pausas.last.barberoId, 'BAR-2');
      expect(pausas.last.diasSemana, {4, 6});

      await adapter.delete('PAU-1');
      final restantes = await adapter.findAll();
      expect(restantes.single.id, 'PAU-2');

      await expectLater(
        adapter.delete('PAU-404'),
        throwsA(isA<PausaNotFoundException>()),
      );
    });

    test('migra la pausa única legada a una pausa general', () async {
      SharedPreferences.resetStatic();
      SharedPreferences.setMockInitialValues({
        'cfg_pausa_inicio': '13:00',
        'cfg_pausa_fin': '14:00',
      });
      preferences = await SharedPreferences.getInstance();
      adapter = SharedPreferencesPausaAdapter(preferences);

      final pausas = await adapter.findAll();
      expect(pausas, hasLength(1));
      expect(pausas.single.id, 'PAU-MIGRADA');
      expect(pausas.single.diasSemana, {1, 2, 3, 4, 5, 6, 7});
      expect(pausas.single.horaInicio, '13:00');
      expect(pausas.single.horaFin, '14:00');
      expect(pausas.single.esGeneral, isTrue);
      expect(preferences.getString('cfg_pausa_inicio'), isNull);
      expect(preferences.getString('cfg_pausa_fin'), isNull);

      final otraVez = await adapter.findAll();
      expect(otraVez, hasLength(1));
      expect(otraVez.single.id, 'PAU-MIGRADA');
    });

    test('sin pausa legada devuelve lista vacía', () async {
      expect(await adapter.findAll(), isEmpty);
    });

    test('guarda y recupera pausas por fecha, rango y todo el día', () async {
      await adapter.save(
        const Pausa(
          id: 'PAU-FECHA',
          tipo: TipoPausa.fecha,
          fechaInicio: '2030-01-16',
          fechaFin: '2030-01-16',
          todoElDia: true,
        ),
      );
      await adapter.save(
        const Pausa(
          id: 'PAU-RANGO',
          tipo: TipoPausa.rango,
          fechaInicio: '2030-01-20',
          fechaFin: '2030-01-25',
          horaInicio: '10:00',
          horaFin: '11:00',
          barberoId: 'BAR-2',
        ),
      );

      final pausas = await adapter.findAll();
      expect(pausas, hasLength(2));
      final fecha = pausas.firstWhere((p) => p.id == 'PAU-FECHA');
      expect(fecha.tipo, TipoPausa.fecha);
      expect(fecha.fechaInicio, '2030-01-16');
      expect(fecha.todoElDia, isTrue);
      expect(fecha.horaInicio, isNull);

      final rango = pausas.firstWhere((p) => p.id == 'PAU-RANGO');
      expect(rango.tipo, TipoPausa.rango);
      expect(rango.fechaFin, '2030-01-25');
      expect(rango.horaInicio, '10:00');
      expect(rango.barberoId, 'BAR-2');
    });

    test('lee pausas guardadas con el formato anterior', () async {
      await preferences.setString(
        'cfg_pausas',
        '[{"id":"PAU-OLD","diasSemana":[1,2],"horaInicio":"10:00",'
            '"horaFin":"11:00","barberoId":null}]',
      );

      final pausas = await adapter.findAll();
      expect(pausas, hasLength(1));
      expect(pausas.single.tipo, TipoPausa.semanal);
      expect(pausas.single.diasSemana, {1, 2});
      expect(pausas.single.todoElDia, isFalse);
      expect(pausas.single.horaInicio, '10:00');
    });
  });
}
