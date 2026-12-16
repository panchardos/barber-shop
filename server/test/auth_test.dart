import 'package:barber_shop_server/auth/auth_service.dart';
import 'package:test/test.dart';

void main() {
  group('AuthService', () {
    late AuthService auth;

    setUp(() {
      auth = AuthService(
        adminUser: 'admin',
        adminPassword: 'clave-demo',
        tokenTtl: const Duration(minutes: 5),
      );
    });

    test('devuelve token con credenciales válidas', () {
      final token = auth.login('admin', 'clave-demo');

      expect(token, isNotNull);
      expect(auth.validate(token), isTrue);
    });

    test('rechaza credenciales inválidas', () {
      expect(auth.login('admin', 'otra'), isNull);
      expect(auth.login('otro', 'clave-demo'), isNull);
    });

    test('invalida el token al cerrar sesión', () {
      final token = auth.login('admin', 'clave-demo')!;

      auth.logout(token);

      expect(auth.validate(token), isFalse);
    });

    test('rechaza tokens desconocidos', () {
      expect(auth.validate('token-inventado'), isFalse);
      expect(auth.validate(null), isFalse);
    });

    test('rechaza un token vencido con reloj inyectado', () {
      var ahora = DateTime.utc(2026, 1, 1, 12);
      final conReloj = AuthService(
        adminUser: 'admin',
        adminPassword: 'clave-demo',
        tokenTtl: const Duration(minutes: 5),
        now: () => ahora,
      );

      final token = conReloj.login('admin', 'clave-demo')!;
      expect(conReloj.validate(token), isTrue);

      ahora = ahora.add(const Duration(minutes: 5, seconds: 1));

      expect(conReloj.validate(token), isFalse);
    });

    test('crea tokens con rol de barbero y asocia el barbero', () {
      final token = auth.createToken(role: 'barbero', barberId: 'BAR-2');
      final info = auth.validateToken(token);

      expect(info, isNotNull);
      expect(info!.esBarbero, isTrue);
      expect(info.esAdmin, isFalse);
      expect(info.barberId, 'BAR-2');
      expect(auth.validate(token), isTrue);
    });
  });
}
