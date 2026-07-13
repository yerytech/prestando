import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dartz/dartz.dart';
import 'package:prestando/core/errors/failures.dart';
import 'package:prestando/core/constants/app_constants.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/domain/usecases/client/get_all_clients.dart';
import 'package:prestando/domain/usecases/client/search_clients.dart';
import 'package:prestando/domain/usecases/client/add_client.dart';
import 'package:prestando/domain/usecases/client/update_client.dart';
import 'package:prestando/domain/usecases/client/delete_client.dart';
import 'package:prestando/data/repositories/client_repository_impl.dart';
import 'package:prestando/data/datasources/local/client_local_datasource.dart';

class ClientListNotifier extends ChangeNotifier {
  final GetAllClients _getAllClients;
  final SearchClients _searchClients;
  final AddClient _addClient;
  final UpdateClient _updateClient;
  final DeleteClient _deleteClient;

  AsyncValue<List<Client>> clientsState = const AsyncValue.loading();
  Timer? _debounceTimer;

  ClientListNotifier()
      : _getAllClients = GetAllClients(
          ClientRepositoryImpl(localDataSource: ClientLocalDataSource()),
        ),
        _searchClients = SearchClients(
          ClientRepositoryImpl(localDataSource: ClientLocalDataSource()),
        ),
        _addClient = AddClient(
          ClientRepositoryImpl(localDataSource: ClientLocalDataSource()),
        ),
        _updateClient = UpdateClient(
          ClientRepositoryImpl(localDataSource: ClientLocalDataSource()),
        ),
        _deleteClient = DeleteClient(
          ClientRepositoryImpl(localDataSource: ClientLocalDataSource()),
        );

  Future<void> loadClients() async {
    clientsState = const AsyncValue.loading();
    notifyListeners();
    final result = await _getAllClients.call();
    result.fold(
      (failure) {
        clientsState = AsyncValue.error(failure, StackTrace.current);
      },
      (clients) {
        clientsState = AsyncValue.data(clients);
      },
    );
    notifyListeners();
  }

  Future<void> searchClients(String query) async {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      Duration(milliseconds: AppConstants.searchDebounceMilliseconds),
      () async {
        clientsState = const AsyncValue.loading();
        notifyListeners();
        final result = await _searchClients.call(query);
        result.fold(
          (failure) {
            clientsState = AsyncValue.error(failure, StackTrace.current);
          },
          (clients) {
            clientsState = AsyncValue.data(clients);
          },
        );
        notifyListeners();
      },
    );
  }

  Future<Either<Failure, Client>> addClient(Client client) async {
    final result = await _addClient.call(client);
    result.fold(
      (failure) {},
      (_) => loadClients(),
    );
    return result;
  }

  Future<Either<Failure, Client>> updateClient(Client client) async {
    final result = await _updateClient.call(client);
    result.fold(
      (failure) {},
      (_) => loadClients(),
    );
    return result;
  }

  Future<Either<Failure, void>> deleteClient(int id) async {
    final result = await _deleteClient.call(id);
    result.fold(
      (failure) {},
      (_) => loadClients(),
    );
    return result;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}

final clientListProvider = ChangeNotifierProvider<ClientListNotifier>((ref) {
  return ClientListNotifier();
});
