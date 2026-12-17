import '../entities/pausa.dart';

abstract class PausaRepository {
  Future<List<Pausa>> findAll();
  Future<void> save(Pausa pausa);
  Future<void> delete(String id);
}
