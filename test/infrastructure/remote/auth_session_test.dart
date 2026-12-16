import 'package:barber_shop/domain/entities/sesion_usuario.dart';
import 'package:barber_shop/infrastructure/remote/auth_session.dart';
import 'package:barber_shop/infrastructure/remote/auth_session_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthSession', () {
    late MemoryAuthSessionStorage storage;
    late DateTime ahora;

    setUp(() {
      storage = MemoryAuthSessionStorage();
      ahora = DateTime.utc(2026, 12, 15, 12);
    });

    test('persiste la sesión y la restaura en una nueva instancia', () {
      final expiry = ahora.add(const Duration(hours: 6));
      final session = AuthSession(storage: storage, now: () => ahora);

      expect(session.isAuthenticated, isFalse);
      expect(
        session.setSession(token: 'token-1', expiresAt: expiry),
        isTrue,
      );
      expect(session.token, 'token-1');
      expect(session.isAuthenticated, isTrue);
      expect(storage.read()?.token, 'token-1');
      expect(storage.read()?.expiresAt, expiry);
      session.dispose();

      final restaurada = AuthSession(storage: storage, now: () => ahora);
      expect(restaurada.isAuthenticated, isTrue);
      expect(restaurada.token, 'token-1');
      expect(restaurada.expiresAt, expiry);
      restaurada.dispose();
    });

    test('persiste rol, barberoId y nombre de la sesión', () {
      final expiry = ahora.add(const Duration(hours: 6));
      final session = AuthSession(storage: storage, now: () => ahora);

      expect(
        session.setSession(
          token: 'token-barbero',
          expiresAt: expiry,
          rol: RolUsuario.barbero,
          barberoId: 'BAR-2',
          nombre: 'Barbero Dos',
        ),
        isTrue,
      );
      expect(session.sesion?.rol, RolUsuario.barbero);
      expect(session.sesion?.barberoId, 'BAR-2');
      session.dispose();

      final restaurada = AuthSession(storage: storage, now: () => ahora);
      expect(restaurada.sesion?.rol, RolUsuario.barbero);
      expect(restaurada.sesion?.barberoId, 'BAR-2');
      expect(restaurada.sesion?.nombre, 'Barbero Dos');
      restaurada.dispose();
    });

    test('descarta una sesión vencida al restaurar', () {
      storage.write(
        StoredAuthSession(
          token: 'token-viejo',
          expiresAt: ahora.subtract(const Duration(minutes: 1)),
        ),
      );

      final session = AuthSession(storage: storage, now: () => ahora);

      expect(session.isAuthenticated, isFalse);
      expect(session.token, isNull);
      expect(storage.read(), isNull);
      session.dispose();
    });

    test('rechaza tokens vacíos o ya vencidos', () {
      final session = AuthSession(storage: storage, now: () => ahora);

      expect(
        session.setSession(
          token: '',
          expiresAt: ahora.add(const Duration(hours: 1)),
        ),
        isFalse,
      );
      expect(session.isAuthenticated, isFalse);

      expect(
        session.setSession(
          token: 'token-viejo',
          expiresAt: ahora.subtract(const Duration(seconds: 1)),
        ),
        isFalse,
      );
      expect(session.isAuthenticated, isFalse);
      expect(storage.read(), isNull);
      session.dispose();
    });

    test('expire limpia la sesión persistida y notifica', () async {
      final session = AuthSession(storage: storage, now: () => ahora);
      session.setSession(
        token: 'token-1',
        expiresAt: ahora.add(const Duration(hours: 6)),
      );
      var expiraciones = 0;
      final suscripcion = session.expiraciones.listen((_) => expiraciones++);

      session.expire();
      await Future<void>.delayed(Duration.zero);

      expect(session.token, isNull);
      expect(session.isAuthenticated, isFalse);
      expect(storage.read(), isNull);
      expect(expiraciones, 1);

      await suscripcion.cancel();
      session.dispose();
    });

    test('al vencer el TTL limpia la sesión y notifica', () async {
      final session = AuthSession(storage: storage);
      var expiraciones = 0;
      final suscripcion = session.expiraciones.listen((_) => expiraciones++);
      session.setSession(
        token: 'token-1',
        expiresAt: DateTime.now().add(const Duration(milliseconds: 30)),
      );

      await Future<void>.delayed(const Duration(milliseconds: 150));

      expect(session.token, isNull);
      expect(session.isAuthenticated, isFalse);
      expect(storage.read(), isNull);
      expect(expiraciones, 1);

      await suscripcion.cancel();
      session.dispose();
    });
  });
}
