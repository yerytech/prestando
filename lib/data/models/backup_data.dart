import 'dart:convert';

class BackupData {
  final String version;
  final String appVersion;
  final DateTime lastBackup;
  final Map<String, dynamic> data;

  const BackupData({
    required this.version,
    required this.appVersion,
    required this.lastBackup,
    required this.data,
  });

  factory BackupData.fromJson(Map<String, dynamic> json) {
    return BackupData(
      version: json['version'] as String? ?? '1.0',
      appVersion: json['appVersion'] as String? ?? '1.0.0',
      lastBackup: DateTime.parse(json['lastBackup'] as String),
      data: json['data'] as Map<String, dynamic>,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'appVersion': appVersion,
      'lastBackup': lastBackup.toIso8601String(),
      'data': data,
    };
  }

  String toJsonString() {
    return const JsonEncoder.withIndent('  ').convert(toJson());
  }

  static BackupData fromJsonString(String jsonString) {
    return BackupData.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
  }

  BackupData copyWith({
    String? version,
    String? appVersion,
    DateTime? lastBackup,
    Map<String, dynamic>? data,
  }) {
    return BackupData(
      version: version ?? this.version,
      appVersion: appVersion ?? this.appVersion,
      lastBackup: lastBackup ?? this.lastBackup,
      data: data ?? this.data,
    );
  }
}
