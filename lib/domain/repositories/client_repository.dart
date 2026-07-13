import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/client.dart';

abstract class ClientRepository {
  Future<Either<Failure, List<Client>>> getAllClients();
  Future<Either<Failure, Client>> getClientById(int id);
  Future<Either<Failure, List<Client>>> searchClients(String query);
  Future<Either<Failure, Client>> addClient(Client client);
  Future<Either<Failure, Client>> updateClient(Client client);
  Future<Either<Failure, void>> deleteClient(int id);
  Future<Either<Failure, bool>> isCedulaTaken(String cedula, {int? excludeId});
  Future<Either<Failure, int>> getTotalClients();
}
