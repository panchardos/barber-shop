abstract class DomainException implements Exception {
  final String message;
  DomainException(this.message);

  @override
  String toString() => message;
}

class PersistenceFailureException extends DomainException {
  PersistenceFailureException(String message)
    : super("Error técnico en el almacenamiento de datos: $message");
}

class TurnoNotFoundException extends DomainException {
  TurnoNotFoundException(String id)
    : super("No se encontró el turno con el identificador: $id");
}

class ServicioNotFoundException extends DomainException {
  ServicioNotFoundException(String id)
    : super("No se encontró el servicio con el identificador: $id");
}

class ConfiguracionFailureException extends DomainException {
  ConfiguracionFailureException(String message)
    : super("Error al acceder a las preferencias locales: $message");
}

class ConfiguracionInvalidaException extends DomainException {
  ConfiguracionInvalidaException(String message)
    : super("Configuración de agenda inválida: $message");
}

class HorarioNoDisponibleException extends DomainException {
  HorarioNoDisponibleException(String fechaYMD, String hora)
    : super("El horario $hora del $fechaYMD no está disponible.");
}

class ServicioInvalidoException extends DomainException {
  ServicioInvalidoException(String message)
    : super("Servicio inválido: $message");
}

class BloqueoNotFoundException extends DomainException {
  BloqueoNotFoundException(String id)
    : super("No se encontró el bloqueo con el identificador: $id");
}

class BloqueoInvalidoException extends DomainException {
  BloqueoInvalidoException(String message)
    : super("Bloqueo inválido: $message");
}

class PausaNotFoundException extends DomainException {
  PausaNotFoundException(String id)
    : super("No se encontró la pausa con el identificador: $id");
}

class PausaInvalidaException extends DomainException {
  PausaInvalidaException(String message) : super("Pausa inválida: $message");
}

class RemoteFailureException extends DomainException {
  RemoteFailureException(String message)
    : super("Error de comunicación con el servidor: $message");
}

class AuthenticationFailureException extends DomainException {
  AuthenticationFailureException(String message)
    : super("No se pudo iniciar sesión: $message");
}

class GaleriaInvalidaException extends DomainException {
  GaleriaInvalidaException(String message) : super("Foto inválida: $message");
}

class FotoGaleriaNotFoundException extends DomainException {
  FotoGaleriaNotFoundException(String id)
    : super("No se encontró la foto con el identificador: $id");
}

class BarberoInvalidoException extends DomainException {
  BarberoInvalidoException(String message)
    : super("Barbero inválido: $message");
}
