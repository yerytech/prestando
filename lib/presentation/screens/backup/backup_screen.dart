import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/core/utils/date_utils.dart' as app_date_utils;
import 'package:prestando/domain/entities/backup.dart';
import 'package:prestando/presentation/providers/backup_providers.dart';
import 'package:prestando/presentation/widgets/common/confirm_dialog.dart';
import 'package:prestando/presentation/widgets/common/empty_state.dart';
import 'package:prestando/presentation/widgets/common/section_header.dart';

class BackUpScreen extends ConsumerStatefulWidget {
  const BackUpScreen({super.key});

  @override
  ConsumerState<BackUpScreen> createState() => _BackUpScreenState();
}

class _BackUpScreenState extends ConsumerState<BackUpScreen> {
  bool _autoBackupEnabled = false;
  int _backupIntervalHours = 24;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(backupProvider).loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notifier = ref.watch(backupProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Respaldos'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatusCard(theme, notifier),
            const SizedBox(height: 20),
            _buildActionButtons(theme, notifier),
            const SizedBox(height: 20),
            _buildAutoBackupSection(theme),
            const SizedBox(height: 20),
            SectionHeader(title: 'Historial de Respaldos'),
            const SizedBox(height: 8),
            _buildBackupHistory(theme, notifier),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme, BackupNotifier notifier) {
    final current = notifier.currentBackup.valueOrNull;
    final statusMessage = notifier.backupStatus.valueOrNull ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_upload, size: 24, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Estado del Respaldo',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (notifier.isBackingUp) ...[
              LinearProgressIndicator(value: notifier.progress),
              const SizedBox(height: 8),
              if (statusMessage.isNotEmpty)
                Text(
                  statusMessage,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
            ] else ...[
              if (current != null) ...[
                _statusRow(theme, 'Ultimo respaldo', app_date_utils.AppDateUtils.formatDateTime(current.createdAt)),
                _statusRow(theme, 'Tamanio', current.formattedSize),
                _statusRow(theme, 'Sincronizacion', _syncLabel(current.syncStatus),
                    valueColor: _syncColor(current.syncStatus)),
                _statusRow(
                  theme,
                  'Hash de integridad',
                  current.integrityHash != null
                      ? current.integrityHash!.length > 20
                          ? '${current.integrityHash!.substring(0, 20)}...'
                          : current.integrityHash!
                      : 'No disponible',
                ),
                if (current.status == BackupStatus.success)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Integridad verificada',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ] else ...[
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No hay respaldos registrados. Crea tu primer respaldo para mantener tus datos seguros.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (statusMessage.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  statusMessage,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme, BackupNotifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: notifier.isBackingUp ? null : () => _createBackup(notifier),
          icon: notifier.isBackingUp
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.backup),
          label: const Text('Crear Respaldo'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: notifier.isBackingUp ? null : () => _uploadToDrive(notifier),
          icon: const Icon(Icons.cloud_upload),
          label: const Text('Subir a Google Drive'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: notifier.isBackingUp ? null : () => _restoreFromDrive(notifier),
          icon: const Icon(Icons.cloud_download),
          label: const Text('Restaurar desde Drive'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: notifier.isBackingUp ? null : () => _restoreFromFile(notifier),
          icon: const Icon(Icons.folder_open),
          label: const Text('Restaurar desde archivo local'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildAutoBackupSection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.schedule, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Respaldo Automatico',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Activar respaldo automatico'),
              value: _autoBackupEnabled,
              onChanged: (v) => setState(() => _autoBackupEnabled = v),
              contentPadding: EdgeInsets.zero,
            ),
            if (_autoBackupEnabled) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Intervalo de respaldo',
                    style: theme.textTheme.bodyMedium,
                  ),
                  DropdownButton<int>(
                    value: _backupIntervalHours,
                    items: const [
                      DropdownMenuItem(value: 6, child: Text('Cada 6 horas')),
                      DropdownMenuItem(value: 12, child: Text('Cada 12 horas')),
                      DropdownMenuItem(value: 24, child: Text('Cada 24 horas')),
                      DropdownMenuItem(value: 48, child: Text('Cada 48 horas')),
                      DropdownMenuItem(value: 72, child: Text('Cada 72 horas')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _backupIntervalHours = v);
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBackupHistory(ThemeData theme, BackupNotifier notifier) {
    final history = notifier.backupHistory;

    return history.when(
      data: (backups) {
        if (backups.isEmpty) {
          return EmptyState(
            title: 'Sin historial',
            subtitle: 'Los respaldos que crees apareceran aqui',
            icon: Icons.history,
          );
        }

        return Column(
          children: List.generate(backups.length, (index) {
            final backup = backups[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: _statusIcon(backup.status),
                title: Text(
                  backup.fileName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${app_date_utils.AppDateUtils.formatDateTime(backup.createdAt)} - ${backup.formattedSize}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _syncIcon(backup.syncStatus, theme),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                  ],
                ),
                onTap: () {},
              ),
            );
          }),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Text('Error: $err'),
      ),
    );
  }

  Widget _statusIcon(BackupStatus status) {
    switch (status) {
      case BackupStatus.success:
        return const CircleAvatar(
          radius: 18,
          backgroundColor: Colors.green,
          child: Icon(Icons.check, color: Colors.white, size: 20),
        );
      case BackupStatus.failed:
        return const CircleAvatar(
          radius: 18,
          backgroundColor: Colors.red,
          child: Icon(Icons.close, color: Colors.white, size: 20),
        );
      case BackupStatus.inProgress:
        return const CircleAvatar(
          radius: 18,
          backgroundColor: Colors.orange,
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          ),
        );
    }
  }

  Widget _syncIcon(SyncStatus status, ThemeData theme) {
    switch (status) {
      case SyncStatus.synced:
        return Icon(Icons.cloud_done, color: Colors.green, size: 18);
      case SyncStatus.pending:
        return Icon(Icons.cloud_upload, color: Colors.orange, size: 18);
      case SyncStatus.error:
        return Icon(Icons.cloud_off, color: Colors.red, size: 18);
    }
  }

  Color _syncColor(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return Colors.green;
      case SyncStatus.pending:
        return Colors.orange;
      case SyncStatus.error:
        return Colors.red;
    }
  }

  String _syncLabel(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return 'Sincronizado';
      case SyncStatus.pending:
        return 'Pendiente';
      case SyncStatus.error:
        return 'Error';
    }
  }

  Widget _statusRow(ThemeData theme, String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createBackup(BackupNotifier notifier) async {
    final result = await notifier.createBackup();
    result.fold(
      (failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${failure.message}'),
            backgroundColor: Colors.red,
          ),
        );
      },
      (backup) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Respaldo creado: ${backup.fileName}'),
            backgroundColor: Colors.green,
          ),
        );
      },
    );
  }

  Future<void> _uploadToDrive(BackupNotifier notifier) async {
    final current = notifier.currentBackup.valueOrNull;
    if (current == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Primero crea un respaldo'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final result = await notifier.uploadToDrive();
    result.fold(
      (failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${failure.message}'),
            backgroundColor: Colors.red,
          ),
        );
      },
      (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Respaldo subido a Drive'),
            backgroundColor: Colors.green,
          ),
        );
      },
    );
  }

  Future<void> _restoreFromDrive(BackupNotifier notifier) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Restaurar desde Drive',
      message: 'Esta accion reemplazara todos los datos actuales. Desea continuar?',
      confirmText: 'Restaurar',
      confirmColor: Colors.red,
    );
    if (!confirmed) return;

    final driveResult = await notifier.listDriveBackups();
    driveResult.fold(
      (failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al listar respaldos: ${failure.message}'),
            backgroundColor: Colors.red,
          ),
        );
      },
      (backups) async {
        if (backups.isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No hay respaldos en Drive'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }

        if (!mounted) return;
        final selected = await showDialog<Backup>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: const Text('Selecciona un respaldo'),
            children: backups.map((b) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, b),
              child: ListTile(
                title: Text(b.fileName),
                subtitle: Text('${app_date_utils.AppDateUtils.formatDateTime(b.createdAt)} - ${b.formattedSize}'),
                leading: const Icon(Icons.backup),
                contentPadding: EdgeInsets.zero,
              ),
            )).toList(),
          ),
        );

        if (selected != null) {
          if (!mounted) return;
          final downloadResult = await notifier.downloadFromDrive(selected.id);
          downloadResult.fold(
            (failure) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: ${failure.message}'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            (backup) {
              if (!mounted) return;
              _performRestore(notifier, backup);
            },
          );
        }
      },
    );
  }

  Future<void> _restoreFromFile(BackupNotifier notifier) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Restaurar desde archivo',
      message: 'Esta accion reemplazara todos los datos actuales. Desea continuar?',
      confirmText: 'Restaurar',
      confirmColor: Colors.red,
    );
    if (!confirmed || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Funcionalidad de seleccion de archivo proximamente'),
      ),
    );
  }

  Future<void> _performRestore(BackupNotifier notifier, Backup backup) async {
    final confirmRestore = await ConfirmDialog.show(
      context,
      title: 'Confirmar Restauracion',
      message: 'Restaurar respaldo de ${app_date_utils.AppDateUtils.formatDateTime(backup.createdAt)}? '
          'Los datos actuales seran reemplazados.',
      confirmText: 'Si, Restaurar',
      confirmColor: Colors.red,
    );
    if (!confirmRestore || !mounted) return;

    final result = await notifier.restoreBackup(backup.fileName);
    result.fold(
      (failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al restaurar: ${failure.message}'),
            backgroundColor: Colors.red,
          ),
        );
      },
      (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Datos restaurados exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      },
    );
  }
}
