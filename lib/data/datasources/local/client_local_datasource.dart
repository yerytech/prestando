import 'package:sqflite/sqflite.dart' hide DatabaseException;
import '../../database/app_database.dart';
import '../../models/client_model.dart';
import '../../../core/errors/exceptions.dart';

class ClientLocalDataSource {
  Future<Database> get _db => AppDatabase.database;

  Future<List<ClientModel>> getAllClients() async {
    try {
      final db = await _db;
      return await ClientModel.getAll(db);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener clientes: $e');
    }
  }

  Future<ClientModel?> getClientById(int id) async {
    try {
      final db = await _db;
      return await ClientModel.getById(db, id);
    } catch (e) {
      throw DatabaseException(message: 'Error al obtener cliente: $e');
    }
  }

  Future<List<ClientModel>> searchClients(String query) async {
    try {
      final db = await _db;
      return await ClientModel.search(db, query);
    } catch (e) {
      throw DatabaseException(message: 'Error al buscar clientes: $e');
    }
  }

  Future<ClientModel> addClient(ClientModel client) async {
    try {
      final db = await _db;
      final id = await ClientModel.insert(db, client);
      final saved = await ClientModel.getById(db, id);
      if (saved == null) {
        throw DatabaseException(message: 'Error al guardar cliente');
      }
      return saved;
    } on DatabaseException {
      rethrow;
    } catch (e) {
      throw DatabaseException(message: 'Error al agregar cliente: $e');
    }
  }

  Future<ClientModel> updateClient(ClientModel client) async {
    try {
      final db = await _db;
      await ClientModel.update(db, client);
      final saved = await ClientModel.getById(db, client.id!);
      if (saved == null) {
        throw NotFoundException(message: 'Cliente no encontrado');
      }
      return saved;
    } on DatabaseException {
      rethrow;
    } on NotFoundException {
      rethrow;
    } catch (e) {
      throw DatabaseException(message: 'Error al actualizar cliente: $e');
    }
  }

  Future<void> deleteClient(int id) async {
    try {
      final db = await _db;
      await ClientModel.delete(db, id);
    } catch (e) {
      throw DatabaseException(message: 'Error al eliminar cliente: $e');
    }
  }

  Future<bool> isCedulaTaken(String cedula, {int? excludeId}) async {
    try {
      final db = await _db;
      return await ClientModel.isCedulaTaken(db, cedula, excludeId: excludeId);
    } catch (e) {
      throw DatabaseException(message: 'Error al verificar cédula: $e');
    }
  }

  Future<int> getTotalClients() async {
    try {
      final db = await _db;
      return await ClientModel.getCount(db);
    } catch (e) {
      throw DatabaseException(message: 'Error al contar clientes: $e');
    }
  }
}
