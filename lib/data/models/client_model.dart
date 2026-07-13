import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../domain/entities/client.dart';

class ClientModel extends Client {
  ClientModel({
    super.id,
    required super.nombre,
    required super.apellido,
    required super.cedula,
    required super.telefono,
    super.direccion,
    super.nota,
    super.fechaRegistro,
    super.activo,
  });

  factory ClientModel.fromEntity(Client client) {
    return ClientModel(
      id: client.id,
      nombre: client.nombre,
      apellido: client.apellido,
      cedula: client.cedula,
      telefono: client.telefono,
      direccion: client.direccion,
      nota: client.nota,
      fechaRegistro: client.fechaRegistro,
      activo: client.activo,
    );
  }

  factory ClientModel.fromMap(Map<String, dynamic> map) {
    return ClientModel(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      apellido: map['apellido'] as String,
      cedula: map['cedula'] as String,
      telefono: map['telefono'] as String,
      direccion: map['direccion'] as String?,
      nota: map['nota'] as String?,
      fechaRegistro: DateTime.parse(map['fecha_registro'] as String),
      activo: (map['activo'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nombre': nombre,
      'apellido': apellido,
      'cedula': cedula,
      'telefono': telefono,
      'direccion': direccion,
      'nota': nota,
      'fecha_registro': fechaRegistro.toIso8601String(),
      'activo': activo ? 1 : 0,
    };
  }

  Client toEntity() => Client(
        id: id,
        nombre: nombre,
        apellido: apellido,
        cedula: cedula,
        telefono: telefono,
        direccion: direccion,
        nota: nota,
        fechaRegistro: fechaRegistro,
        activo: activo,
      );

  static Future<List<ClientModel>> getAll(Database db) async {
    final maps = await db.query(
      DbConstants.tableClients,
      orderBy: 'nombre ASC, apellido ASC',
    );
    return maps.map((m) => ClientModel.fromMap(m)).toList();
  }

  static Future<ClientModel?> getById(Database db, int id) async {
    final maps = await db.query(
      DbConstants.tableClients,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return ClientModel.fromMap(maps.first);
  }

  static Future<List<ClientModel>> search(Database db, String query) async {
    final pattern = '%$query%';
    final maps = await db.query(
      DbConstants.tableClients,
      where: 'nombre LIKE ? OR apellido LIKE ? OR cedula LIKE ? OR telefono LIKE ?',
      whereArgs: [pattern, pattern, pattern, pattern],
      orderBy: 'nombre ASC',
    );
    return maps.map((m) => ClientModel.fromMap(m)).toList();
  }

  static Future<int> insert(Database db, ClientModel client) async {
    return db.insert(DbConstants.tableClients, client.toMap());
  }

  static Future<int> update(Database db, ClientModel client) async {
    return db.update(
      DbConstants.tableClients,
      client.toMap(),
      where: 'id = ?',
      whereArgs: [client.id],
    );
  }

  static Future<int> delete(Database db, int id) async {
    return db.delete(
      DbConstants.tableClients,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<bool> isCedulaTaken(Database db, String cedula, {int? excludeId}) async {
    final maps = await db.query(
      DbConstants.tableClients,
      where: 'cedula = ?${excludeId != null ? ' AND id != ?' : ''}',
      whereArgs: excludeId != null ? [cedula, excludeId] : [cedula],
    );
    return maps.isNotEmpty;
  }

  static Future<int> getCount(Database db) async {
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM ${DbConstants.tableClients} WHERE activo = 1');
    return (result.first['count'] as int?) ?? 0;
  }
}
