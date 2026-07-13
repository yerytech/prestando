import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/client.dart';
import '../../repositories/client_repository.dart';

class GetClient {
  final ClientRepository repository;

  GetClient(this.repository);

  Future<Either<Failure, Client>> call(int id) => repository.getClientById(id);
}
