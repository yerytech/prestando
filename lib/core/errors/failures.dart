import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;

  const Failure({required this.message});

  @override
  List<Object> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure({super.message = 'Error de conexión con el servidor'});
}

class DatabaseFailure extends Failure {
  const DatabaseFailure({super.message = 'Error en la base de datos'});
}

class CacheFailure extends Failure {
  const CacheFailure({super.message = 'Error de caché'});
}

class AuthFailure extends Failure {
  const AuthFailure({super.message = 'Error de autenticación'});
}

class BackupFailure extends Failure {
  const BackupFailure({super.message = 'Error al realizar el respaldo'});
}

class RestoreFailure extends Failure {
  const RestoreFailure({super.message = 'Error al restaurar el respaldo'});
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message});
}

class DuplicateRecordFailure extends Failure {
  const DuplicateRecordFailure({super.message = 'El registro ya existe'});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({super.message = 'Registro no encontrado'});
}

class PrintingFailure extends Failure {
  const PrintingFailure({super.message = 'Error al imprimir'});
}
