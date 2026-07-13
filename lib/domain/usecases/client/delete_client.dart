import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../repositories/client_repository.dart';

class DeleteClient {
  final ClientRepository repository;

  DeleteClient(this.repository);

  Future<Either<Failure, void>> call(int id) async {
    if (id <= 0) {
      return Left(ValidationFailure(message: 'ID de cliente inválido'));
    }
    return repository.deleteClient(id);
  }
}
