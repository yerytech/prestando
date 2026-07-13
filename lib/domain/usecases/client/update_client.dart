import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/client.dart';
import '../../repositories/client_repository.dart';

class UpdateClient {
  final ClientRepository repository;

  UpdateClient(this.repository);

  Future<Either<Failure, Client>> call(Client client) async {
    if (client.id == null) {
      return Left(ValidationFailure(message: 'ID de cliente requerido'));
    }
    final cedulaTaken = await repository.isCedulaTaken(client.cedula, excludeId: client.id);
    return cedulaTaken.fold(
      (failure) => Left(failure),
      (isTaken) {
        if (isTaken) {
          return Left(DuplicateRecordFailure(message: 'La cédula/ID ya está registrada'));
        }
        return repository.updateClient(client);
      },
    );
  }
}
