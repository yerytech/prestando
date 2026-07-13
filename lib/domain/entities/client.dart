class Client {
  final int? id;
  final String nombre;
  final String apellido;
  final String cedula;
  final String telefono;
  final String? direccion;
  final String? nota;
  final DateTime fechaRegistro;
  final bool activo;

  Client({
    this.id,
    required this.nombre,
    required this.apellido,
    required this.cedula,
    required this.telefono,
    this.direccion,
    this.nota,
    DateTime? fechaRegistro,
    this.activo = true,
  }) : fechaRegistro = fechaRegistro ?? DateTime.now();

  String get nombreCompleto => '$nombre $apellido';

  Client copyWith({
    int? id,
    String? nombre,
    String? apellido,
    String? cedula,
    String? telefono,
    String? direccion,
    String? nota,
    DateTime? fechaRegistro,
    bool? activo,
  }) {
    return Client(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      cedula: cedula ?? this.cedula,
      telefono: telefono ?? this.telefono,
      direccion: direccion ?? this.direccion,
      nota: nota ?? this.nota,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
      activo: activo ?? this.activo,
    );
  }
}
