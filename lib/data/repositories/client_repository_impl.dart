import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import '../datasources/local/client_local_datasource.dart';
import '../models/client_model.dart';

class ClientRepositoryImpl implements ClientRepository {
  final ClientLocalDataSource localDataSource;

  ClientRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, List<Client>>> getAllClients() async {
    try {
      final clients = await localDataSource.getAllClients();
      return Right(clients.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Client>> getClientById(int id) async {
    try {
      final client = await localDataSource.getClientById(id);
      if (client == null) return Left(NotFoundFailure());
      return Right(client.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Client>>> searchClients(String query) async {
    try {
      final clients = await localDataSource.searchClients(query);
      return Right(clients.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Client>> addClient(Client client) async {
    try {
      final model = ClientModel.fromEntity(client);
      final saved = await localDataSource.addClient(model);
      return Right(saved.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Client>> updateClient(Client client) async {
    try {
      final model = ClientModel.fromEntity(client);
      final saved = await localDataSource.updateClient(model);
      return Right(saved.toEntity());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteClient(int id) async {
    try {
      await localDataSource.deleteClient(id);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> isCedulaTaken(String cedula, {int? excludeId}) async {
    try {
      final taken = await localDataSource.isCedulaTaken(cedula, excludeId: excludeId);
      return Right(taken);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> getTotalClients() async {
    try {
      final count = await localDataSource.getTotalClients();
      return Right(count);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}
