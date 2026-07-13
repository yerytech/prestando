import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/client.dart';
import '../../repositories/client_repository.dart';

class GetAllClients {
  final ClientRepository repository;

  GetAllClients(this.repository);

  Future<Either<Failure, List<Client>>> call() => repository.getAllClients();
}
