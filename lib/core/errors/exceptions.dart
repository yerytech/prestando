class ServerException implements Exception {
  final String message;
  const ServerException({this.message = 'Error de conexión'});

  @override
  String toString() => message;
}

class DatabaseException implements Exception {
  final String message;
  const DatabaseException({this.message = 'Error en la base de datos'});

  @override
  String toString() => message;
}

class AuthException implements Exception {
  final String message;
  const AuthException({this.message = 'Error de autenticación'});

  @override
  String toString() => message;
}

class BackupException implements Exception {
  final String message;
  const BackupException({this.message = 'Error en el respaldo'});

  @override
  String toString() => message;
}

class RestoreException implements Exception {
  final String message;
  const RestoreException({this.message = 'Error al restaurar'});

  @override
  String toString() => message;
}

class ValidationException implements Exception {
  final String message;
  const ValidationException({required this.message});

  @override
  String toString() => message;
}

class DuplicateRecordException implements Exception {
  final String message;
  const DuplicateRecordException({this.message = 'Registro duplicado'});

  @override
  String toString() => message;
}

class NotFoundException implements Exception {
  final String message;
  const NotFoundException({this.message = 'Registro no encontrado'});

  @override
  String toString() => message;
}
