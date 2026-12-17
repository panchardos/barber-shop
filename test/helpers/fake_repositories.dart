import 'dart:async';
import 'dart:typed_data';

import 'package:barber_shop/domain/entities/barbero.dart';
import 'package:barber_shop/domain/entities/bloqueo.dart';
import 'package:barber_shop/domain/entities/configuracion_agenda.dart';
import 'package:barber_shop/domain/entities/estado_turno.dart';
import 'package:barber_shop/domain/entities/foto_galeria.dart';
import 'package:barber_shop/domain/entities/pausa.dart';
import 'package:barber_shop/domain/entities/servicio.dart';
import 'package:barber_shop/domain/entities/sesion_usuario.dart';
import 'package:barber_shop/domain/entities/turno.dart';
import 'package:barber_shop/domain/exceptions/domain_exceptions.dart';
import 'package:barber_shop/domain/ports/auth_repository.dart';
import 'package:barber_shop/domain/ports/barbero_repository.dart';
import 'package:barber_shop/domain/ports/bloqueo_repository.dart';
import 'package:barber_shop/domain/ports/configuracion_repository.dart';
import 'package:barber_shop/domain/ports/galeria_repository.dart';
import 'package:barber_shop/domain/ports/pausa_repository.dart';
import 'package:barber_shop/domain/ports/servicio_repository.dart';
import 'package:barber_shop/domain/ports/turno_repository.dart';

class FakeTurnoRepository implements TurnoRepository {
  FakeTurnoRepository({List<Turno>? turnos}) : turnos = turnos ?? [];

  final List<Turno> turnos;
  bool failOnSave = false;
  bool failOnCancelar = false;

  @override
  Future<void> save(Turno turno) async {
    if (failOnSave) {
      throw PersistenceFailureException('Fallo simulado al guardar');
    }

    final index = turnos.indexWhere((t) => t.id == turno.id);
    if (index >= 0) {
      turnos[index] = turno;
    } else {
      turnos.add(turno);
    }
  }

  @override
  Future<List<Turno>> findByDate(String fechaYMD, {String? barberoId}) async {
    return turnos
        .where(
          (t) =>
              t.fechaYMD == fechaYMD &&
              t.estado == EstadoTurno.reservado &&
              (barberoId == null ||
                  t.barberoId == null ||
                  t.barberoId == barberoId),
        )
        .toList();
  }

  @override
  Future<List<Turno>> findOcupadosByDate(String fechaYMD) {
    return findByDate(fechaYMD);
  }

  @override
  Future<void> cancelar(String id) async {
    if (failOnCancelar) {
      throw PersistenceFailureException('Fallo simulado al cancelar');
    }

    final index = turnos.indexWhere((t) => t.id == id);
    if (index < 0) {
      throw TurnoNotFoundException(id);
    }
    turnos[index] = turnos[index].copyWith(estado: EstadoTurno.cancelado);
  }

  @override
  Future<List<Turno>> findByClienteTelefono(String telefono) async {
    return turnos.where((t) => t.cliente.telefono == telefono).toList();
  }
}

class FakeBloqueoRepository implements BloqueoRepository {
  FakeBloqueoRepository({List<Bloqueo>? bloqueos})
    : bloqueos = bloqueos ?? [];

  final List<Bloqueo> bloqueos;
  bool failOnSave = false;
  bool failOnDelete = false;

  @override
  Future<void> save(Bloqueo bloqueo) async {
    if (failOnSave) {
      throw PersistenceFailureException('Fallo simulado al guardar');
    }
    final index = bloqueos.indexWhere((b) => b.id == bloqueo.id);
    if (index >= 0) {
      bloqueos[index] = bloqueo;
    } else {
      bloqueos.add(bloqueo);
    }
  }

  @override
  Future<void> delete(String id) async {
    if (failOnDelete) {
      throw PersistenceFailureException('Fallo simulado al eliminar');
    }
    final index = bloqueos.indexWhere((b) => b.id == id);
    if (index < 0) {
      throw BloqueoNotFoundException(id);
    }
    bloqueos.removeAt(index);
  }

  @override
  Future<List<Bloqueo>> findByDate(String fechaYMD) async {
    return bloqueos
        .where((bloqueo) => bloqueo.fechaYMD == fechaYMD)
        .toList();
  }
}

class FakePausaRepository implements PausaRepository {
  FakePausaRepository({List<Pausa>? pausas}) : pausas = pausas ?? [];

  final List<Pausa> pausas;
  bool failOnSave = false;
  bool failOnDelete = false;

  @override
  Future<void> save(Pausa pausa) async {
    if (failOnSave) {
      throw PersistenceFailureException('Fallo simulado al guardar');
    }
    final index = pausas.indexWhere((p) => p.id == pausa.id);
    if (index >= 0) {
      pausas[index] = pausa;
    } else {
      pausas.add(pausa);
    }
  }

  @override
  Future<void> delete(String id) async {
    if (failOnDelete) {
      throw PersistenceFailureException('Fallo simulado al eliminar');
    }
    final index = pausas.indexWhere((p) => p.id == id);
    if (index < 0) {
      throw PausaNotFoundException(id);
    }
    pausas.removeAt(index);
  }

  @override
  Future<List<Pausa>> findAll() async {
    return List.unmodifiable(pausas);
  }
}

class FakeServicioRepository implements ServicioRepository {
  FakeServicioRepository({List<Servicio>? servicios})
    : servicios = servicios ?? [];

  final List<Servicio> servicios;
  bool failOnSave = false;
  bool failOnUpdate = false;

  @override
  Future<List<Servicio>> findAll() async {
    return List.unmodifiable(servicios);
  }

  @override
  Future<Servicio?> findById(String id) async {
    for (final servicio in servicios) {
      if (servicio.id == id) {
        return servicio;
      }
    }
    return null;
  }

  @override
  Future<void> save(Servicio servicio) async {
    if (failOnSave) {
      throw PersistenceFailureException('Fallo simulado al guardar');
    }

    final index = servicios.indexWhere((s) => s.id == servicio.id);
    if (index >= 0) {
      servicios[index] = servicio;
    } else {
      servicios.add(servicio);
    }
  }

  @override
  Future<void> updatePrecio(String id, double nuevoPrecio) async {
    if (failOnUpdate) {
      throw PersistenceFailureException('Fallo simulado al actualizar');
    }

    final index = servicios.indexWhere((s) => s.id == id);
    if (index < 0) {
      throw ServicioNotFoundException(id);
    }

    servicios[index] = servicios[index].copyWith(precio: nuevoPrecio);
  }
}

class FakeConfiguracionRepository implements ConfiguracionRepository {
  ConfiguracionAgenda configuracion = ConfiguracionAgenda.defaults();
  bool modoOscuro = false;
  bool failOnSave = false;

  @override
  Future<void> saveHorarioAtencion(ConfiguracionAgenda configuracion) async {
    if (failOnSave) {
      throw ConfiguracionFailureException('Fallo simulado al guardar');
    }
    this.configuracion = configuracion;
  }

  @override
  Future<ConfiguracionAgenda> getHorarioAtencion() async {
    return configuracion;
  }

  @override
  Future<void> saveModoOscuro(bool esModoOscuro) async {
    modoOscuro = esModoOscuro;
  }

  @override
  Future<bool> getModoOscuro() async {
    return modoOscuro;
  }
}

class FakeAuthRepository implements AuthRepository {
  bool autenticado = false;
  bool failOnLogin = false;
  String? _token;
  RolUsuario rol = RolUsuario.admin;
  String? barberoId;
  String nombre = 'Administrador';
  final StreamController<void> _sesionExpirada =
      StreamController<void>.broadcast();

  @override
  Future<void> login({
    required String usuario,
    required String password,
  }) async {
    if (failOnLogin) {
      throw AuthenticationFailureException('Credenciales inválidas.');
    }
    autenticado = true;
    _token = 'token-demo';
  }

  @override
  Future<void> logout() async {
    autenticado = false;
    _token = null;
  }

  @override
  bool get estaAutenticado => autenticado;

  @override
  String? get token => _token;

  @override
  SesionUsuario? get sesionActual => autenticado
      ? SesionUsuario(rol: rol, barberoId: barberoId, nombre: nombre)
      : null;

  @override
  Stream<void> get sesionExpirada => _sesionExpirada.stream;

  bool get tieneOyentes => _sesionExpirada.hasListener;

  void simularExpiracion() {
    autenticado = false;
    _token = null;
    _sesionExpirada.add(null);
  }

  Future<void> dispose() => _sesionExpirada.close();
}

class FakeGaleriaRepository implements GaleriaRepository {
  final List<FotoGaleria> fotos = [];
  bool failOnFindAll = false;
  bool failOnSubir = false;
  bool failOnEliminar = false;
  bool failOnReordenar = false;
  int _secuencia = 0;

  @override
  Future<List<FotoGaleria>> findAll() async {
    if (failOnFindAll) {
      throw PersistenceFailureException('Fallo simulado al cargar la galería');
    }
    final ordenadas = [...fotos]..sort((a, b) => a.orden.compareTo(b.orden));
    return List.unmodifiable(ordenadas);
  }

  @override
  Future<void> subir({
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (failOnSubir) {
      throw PersistenceFailureException('Fallo simulado al subir la foto');
    }
    final id = 'GAL-${++_secuencia}';
    fotos.add(
      FotoGaleria(
        id: id,
        imagenUrl: 'http://demo.test/api/gallery/$id/image',
        orden: fotos.length,
      ),
    );
  }

  @override
  Future<void> eliminar(String id) async {
    if (failOnEliminar) {
      throw PersistenceFailureException('Fallo simulado al eliminar la foto');
    }
    final index = fotos.indexWhere((foto) => foto.id == id);
    if (index < 0) {
      throw FotoGaleriaNotFoundException(id);
    }
    fotos.removeAt(index);
    _reindexar();
  }

  @override
  Future<void> reordenar(List<String> ids) async {
    if (failOnReordenar) {
      throw PersistenceFailureException(
        'Fallo simulado al reordenar la galería',
      );
    }
    final porId = {for (final foto in fotos) foto.id: foto};
    final reordenadas = <FotoGaleria>[];
    for (var i = 0; i < ids.length; i++) {
      final foto = porId[ids[i]];
      if (foto == null) {
        throw PersistenceFailureException('Lista de fotos inválida');
      }
      reordenadas.add(
        FotoGaleria(id: foto.id, imagenUrl: foto.imagenUrl, orden: i),
      );
    }
    fotos
      ..clear()
      ..addAll(reordenadas);
  }

  void _reindexar() {
    for (var i = 0; i < fotos.length; i++) {
      final foto = fotos[i];
      fotos[i] = FotoGaleria(
        id: foto.id,
        imagenUrl: foto.imagenUrl,
        orden: i,
      );
    }
  }
}

class FakeBarberoRepository implements BarberoRepository {
  final List<Barbero> barberos;
  bool failOnFind = false;
  bool failOnSave = false;

  FakeBarberoRepository({List<Barbero>? barberos})
    : barberos =
          barberos ??
          [
            const Barbero(
              id: 'BAR-1',
              nombre: 'Barbero 1',
              usuario: 'barbero1',
              activo: true,
            ),
          ];

  @override
  Future<List<Barbero>> findActivos() async {
    if (failOnFind) {
      throw PersistenceFailureException('Fallo simulado al cargar barberos');
    }
    return barberos.where((barbero) => barbero.activo).toList();
  }

  @override
  Future<List<Barbero>> findAll() async {
    if (failOnFind) {
      throw PersistenceFailureException('Fallo simulado al cargar barberos');
    }
    return List.unmodifiable(barberos);
  }

  @override
  Future<void> crear({
    required String nombre,
    required String usuario,
    required String password,
  }) async {
    if (failOnSave) {
      throw PersistenceFailureException('Fallo simulado al guardar barbero');
    }
    final existe = barberos.any(
      (barbero) => barbero.usuario.toLowerCase() == usuario.toLowerCase(),
    );
    if (existe) {
      throw PersistenceFailureException(
        'Ya existe un barbero con ese usuario.',
      );
    }
    barberos.add(
      Barbero(
        id: 'BAR-${barberos.length + 1}',
        nombre: nombre,
        usuario: usuario,
        activo: true,
      ),
    );
  }

  @override
  Future<void> actualizar({
    required String id,
    required String nombre,
    required String usuario,
    required bool activo,
    String? password,
  }) async {
    if (failOnSave) {
      throw PersistenceFailureException('Fallo simulado al guardar barbero');
    }
    final index = barberos.indexWhere((barbero) => barbero.id == id);
    if (index < 0) {
      throw PersistenceFailureException('Barbero no encontrado.');
    }
    final existe = barberos.any(
      (barbero) =>
          barbero.id != id &&
          barbero.usuario.toLowerCase() == usuario.toLowerCase(),
    );
    if (existe) {
      throw PersistenceFailureException(
        'Ya existe un barbero con ese usuario.',
      );
    }
    barberos[index] = barberos[index].copyWith(
      nombre: nombre,
      usuario: usuario,
      activo: activo,
    );
  }
}
