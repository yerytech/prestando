class ServerException implements Exception {
  final String message;
  const ServerException({this.message = 'Error de conexión'});
}

class DatabaseException implements Exception {
  final String message;
  const DatabaseException({this.message = 'Error en la base de datos'});
}

class AuthException implements Exception {
  final String message;
  const AuthException({this.message = 'Error de autenticación'});
}

class BackupException implements Exception {
  final String message;
  const BackupException({this.message = 'Error en el respaldo'});
}

class RestoreException implements Exception {
  final String message;
  const RestoreException({this.message = 'Error al restaurar'});
}

class ValidationException implements Exception {
  final String message;
  const ValidationException({required this.message});
}

class DuplicateRecordException implements Exception {
  final String message;
  const DuplicateRecordException({this.message = 'Registro duplicado'});
}

class NotFoundException implements Exception {
  final String message;
  const NotFoundException({this.message = 'Registro no encontrado'});
}
