import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/client.dart';
import '../../repositories/client_repository.dart';

class AddClient {
  final ClientRepository repository;

  AddClient(this.repository);

  Future<Either<Failure, Client>> call(Client client) async {
    final cedulaTaken = await repository.isCedulaTaken(client.cedula);
    return cedulaTaken.fold(
      (failure) => Left(failure),
      (isTaken) {
        if (isTaken) {
          return Left(DuplicateRecordFailure(message: 'La cédula/ID ya está registrada'));
        }
        return repository.addClient(client);
      },
    );
  }
}
