import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/client.dart';
import '../../repositories/client_repository.dart';

class SearchClients {
  final ClientRepository repository;

  SearchClients(this.repository);

  Future<Either<Failure, List<Client>>> call(String query) async {
    if (query.trim().isEmpty) {
      return repository.getAllClients();
    }
    return repository.searchClients(query.trim());
  }
}
