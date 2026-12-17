import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/pausa.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/pausa_repository.dart';

class SharedPreferencesPausaAdapter implements PausaRepository {
  static const String _keyPausas = "cfg_pausas";
  static const String _keyLegacyPausaInicio = "cfg_pausa_inicio";
  static const String _keyLegacyPausaFin = "cfg_pausa_fin";

  final SharedPreferences _prefs;

  SharedPreferencesPausaAdapter(this._prefs);

  @override
  Future<List<Pausa>> findAll() async {
    try {
      final pausas = await _leerPausas();
      pausas.sort((a, b) {
        final porTipo = a.tipo.index.compareTo(b.tipo.index);
        if (porTipo != 0) return porTipo;
        final porHora = (a.horaInicio ?? '').compareTo(b.horaInicio ?? '');
        if (porHora != 0) return porHora;
        final porFecha = (a.fechaInicio ?? '').compareTo(b.fechaInicio ?? '');
        if (porFecha != 0) return porFecha;
        return a.id.compareTo(b.id);
      });
      return pausas;
    } catch (e) {
      if (e is PersistenceFailureException) rethrow;
      throw PersistenceFailureException(
        "No se pudieron cargar las pausas: $e",
      );
    }
  }

  @override
  Future<void> save(Pausa pausa) async {
    try {
      final pausas = await _leerPausas();
      final index = pausas.indexWhere((p) => p.id == pausa.id);
      if (index >= 0) {
        pausas[index] = pausa;
      } else {
        pausas.add(pausa);
      }
      await _guardarPausas(pausas);
    } catch (e) {
      if (e is PersistenceFailureException) rethrow;
      throw PersistenceFailureException(
        "No se pudo guardar la pausa ${pausa.id}: $e",
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      final pausas = await _leerPausas();
      final index = pausas.indexWhere((p) => p.id == id);
      if (index < 0) {
        throw PausaNotFoundException(id);
      }
      pausas.removeAt(index);
      await _guardarPausas(pausas);
    } catch (e) {
      if (e is PausaNotFoundException || e is PersistenceFailureException) {
        rethrow;
      }
      throw PersistenceFailureException(
        "No se pudo eliminar la pausa $id: $e",
      );
    }
  }

  Future<List<Pausa>> _leerPausas() async {
    final raw = _prefs.getString(_keyPausas);
    if (raw == null) {
      return _migrarLegado();
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw PersistenceFailureException(
        "El formato de pausas guardado es inválido.",
      );
    }
    return decoded
        .map((item) => _fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Pausa>> _migrarLegado() async {
    final inicio = _prefs.getString(_keyLegacyPausaInicio);
    final fin = _prefs.getString(_keyLegacyPausaFin);
    if (inicio == null ||
        inicio.trim().isEmpty ||
        fin == null ||
        fin.trim().isEmpty) {
      return [];
    }
    final pausa = Pausa(
      id: 'PAU-MIGRADA',
      tipo: TipoPausa.semanal,
      diasSemana: const {1, 2, 3, 4, 5, 6, 7},
      horaInicio: inicio,
      horaFin: fin,
    );
    final pausas = [pausa];
    await _guardarPausas(pausas);
    await _prefs.remove(_keyLegacyPausaInicio);
    await _prefs.remove(_keyLegacyPausaFin);
    return pausas;
  }

  Future<void> _guardarPausas(List<Pausa> pausas) async {
    final data = pausas.map(_toJson).toList();
    await _prefs.setString(_keyPausas, jsonEncode(data));
  }

  Map<String, dynamic> _toJson(Pausa pausa) {
    final dias = pausa.diasSemana.toList()..sort();
    return {
      'id': pausa.id,
      'tipo': pausa.tipo.name,
      'diasSemana': dias,
      'fechaInicio': pausa.fechaInicio,
      'fechaFin': pausa.fechaFin,
      'todoElDia': pausa.todoElDia,
      'horaInicio': pausa.horaInicio,
      'horaFin': pausa.horaFin,
      'barberoId': pausa.barberoId,
    };
  }

  Pausa _fromJson(Map<String, dynamic> json) {
    final diasRaw = json['diasSemana'];
    final dias = diasRaw is List
        ? diasRaw
              .whereType<num>()
              .map((dia) => dia.toInt())
              .where((dia) => dia >= 1 && dia <= 7)
              .toSet()
        : <int>{};
    final tipoRaw = json['tipo'] as String?;
    final tipo = switch (tipoRaw) {
      'fecha' => TipoPausa.fecha,
      'rango' => TipoPausa.rango,
      _ => TipoPausa.semanal,
    };
    return Pausa(
      id: json['id'] as String,
      tipo: tipo,
      diasSemana: dias,
      fechaInicio: json['fechaInicio'] as String?,
      fechaFin: json['fechaFin'] as String?,
      todoElDia: json['todoElDia'] as bool? ?? false,
      horaInicio: json['horaInicio'] as String?,
      horaFin: json['horaFin'] as String?,
      barberoId: json['barberoId'] as String?,
    );
  }
}
