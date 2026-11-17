import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:prestando/core/constants/app_constants.dart';
import 'package:prestando/core/services/pdf_generation_service.dart';
import 'package:prestando/core/utils/validators.dart';
import 'package:prestando/data/repositories/business_repository_impl.dart';
import 'package:prestando/domain/repositories/business_repository.dart';
import 'package:prestando/presentation/providers/auth_providers.dart';
import 'package:prestando/presentation/providers/backup_providers.dart';
import 'package:prestando/presentation/providers/business_settings_provider.dart';
import 'package:prestando/presentation/providers/theme_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _businessRepository = BusinessRepositoryImpl();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _rncController;
  late TextEditingController _lateFeeRateController;
  late TextEditingController _lateFeeGraceController;

  BusinessSettings _settings = const BusinessSettings();
  bool _isLoading = true;
  bool _isSaving = false;
  String? _logoPath;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _rncController = TextEditingController();
    _lateFeeRateController = TextEditingController();
    _lateFeeGraceController = TextEditingController();
    _loadSettings();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _rncController.dispose();
    _lateFeeRateController.dispose();
    _lateFeeGraceController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    final result = await _businessRepository.getSettings();
    result.fold((_) {}, (settings) {
      _settings = settings;
      _nameController.text = settings.businessName;
      _addressController.text = settings.address ?? '';
      _phoneController.text = settings.phone ?? '';
      _emailController.text = settings.email ?? '';
      _rncController.text = settings.rnc ?? '';
      _lateFeeRateController.text = settings.lateFeeRate.toString();
      _lateFeeGraceController.text = settings.lateFeeGraceDays.toString();
      _logoPath = settings.logoPath;
    });
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final updated = _settings.copyWith(
      businessName: _nameController.text.trim(),
      address: _addressController.text.trim().isEmpty
          ? null
          : _addressController.text.trim(),
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      rnc: _rncController.text.trim().isEmpty
          ? null
          : _rncController.text.trim(),
      logoPath: _logoPath,
      lateFeeRate:
          double.tryParse(
            _lateFeeRateController.text.trim().replaceAll(',', '.'),
          ) ??
          _settings.lateFeeRate,
      lateFeeGraceDays:
          int.tryParse(_lateFeeGraceController.text.trim()) ??
          _settings.lateFeeGraceDays,
    );

    final result = await _businessRepository.updateSettings(updated);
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
        setState(() => _settings = updated);
        ref.invalidate(businessSettingsProvider);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Configuracion guardada'),
            backgroundColor: Colors.green,
          ),
        );
      },
    );

    if (mounted) setState(() => _isSaving = false);
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final result = await _businessRepository.saveLogoPermanently(image.path);
      result.fold((_) {}, (path) {
        setState(() => _logoPath = path);
        ref.invalidate(businessSettingsProvider);
      });
    }
  }

  Future<void> _deleteLogo() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar logo'),
        content: const Text('¿Estas seguro de eliminar el logo del negocio?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final result = await _businessRepository.deleteLogo();
    result.fold((_) {}, (_) {
      setState(() => _logoPath = null);
      ref.invalidate(businessSettingsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authNotifier = ref.watch(authProvider);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Configuracion')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuracion'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveSettings,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Guardar'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildNegocioSection(theme),
              const SizedBox(height: 24),
              _buildPreferenciasSection(theme),
              const SizedBox(height: 24),
              _buildRespaldoSection(theme),
              const SizedBox(height: 24),
              _buildCuentaSection(theme, authNotifier),
              const SizedBox(height: 24),
              _buildAcercaDeSection(theme),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNegocioSection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.store, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Negocio',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickLogo,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.3,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: _logoPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.file(
                                File(_logoPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _logoPlaceholder(theme),
                              ),
                            )
                          : _logoPlaceholder(theme),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_logoPath != null)
                    TextButton.icon(
                      onPressed: _deleteLogo,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Eliminar logo'),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre del Negocio',
                prefixIcon: Icon(Icons.badge),
              ),
              validator: (v) =>
                  Validators.validateRequired(v, fieldName: 'El nombre'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Direccion (opcional)',
                prefixIcon: Icon(Icons.location_on),
              ),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Telefono (opcional)',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email (opcional)',
                prefixIcon: Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: Validators.validateEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _rncController,
              decoration: const InputDecoration(
                labelText: 'RNC (opcional)',
                prefixIcon: Icon(Icons.assignment),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logoPlaceholder(ThemeData theme) {
    return Icon(
      Icons.add_photo_alternate,
      size: 32,
      color: theme.colorScheme.primary,
    );
  }

  Widget _buildPreferenciasSection(ThemeData theme) {
    final themeMode = ref.watch(themeModeProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Preferencias',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Intereses Acumulativos por defecto'),
              subtitle: const Text('Los intereses no pagados se acumulan'),
              value: _settings.defaultCumulativeInterest,
              onChanged: (v) {
                setState(() {
                  _settings = _settings.copyWith(defaultCumulativeInterest: v);
                });
              },
              secondary: const Icon(Icons.auto_graph),
              contentPadding: EdgeInsets.zero,
            ),
            const Divider(height: 4),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tipo de Prestamo por defecto'),
              subtitle: Text(
                _settings.defaultLoanType == 'weekly' ? 'Semanal' : 'Mensual',
              ),
              leading: const Icon(Icons.date_range),
              trailing: DropdownButton<String>(
                value: _settings.defaultLoanType,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'weekly', child: Text('Semanal')),
                  DropdownMenuItem(value: 'monthly', child: Text('Mensual')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _settings = _settings.copyWith(defaultLoanType: v);
                    });
                  }
                },
              ),
            ),
            const Divider(height: 4),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tamaño de impresión'),
              subtitle: const Text(
                'Impresora térmica o A4 (impresión y compartir)',
              ),
              leading: const Icon(Icons.print),
              trailing: DropdownButton<String>(
                value: _settings.defaultPaperSize,
                underline: const SizedBox(),
                items: [
                  for (final size in ReceiptPaperSize.values)
                    DropdownMenuItem(value: size.name, child: Text(size.label)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _settings = _settings.copyWith(defaultPaperSize: v);
                    });
                  }
                },
              ),
            ),
            const Divider(height: 4),
            SwitchListTile(
              title: const Text('Modo Oscuro'),
              value: themeMode == ThemeMode.dark,
              onChanged: (v) {
                ref.read(themeModeProvider.notifier).state = v
                    ? ThemeMode.dark
                    : ThemeMode.light;
              },
              secondary: const Icon(Icons.dark_mode),
              contentPadding: EdgeInsets.zero,
            ),
            const Divider(height: 4),
            SwitchListTile(
              title: const Text('Notificaciones'),
              subtitle: const Text('Recordatorios de pagos pendientes'),
              value: _settings.notificationsEnabled,
              onChanged: (v) {
                setState(() {
                  _settings = _settings.copyWith(notificationsEnabled: v);
                });
              },
              secondary: const Icon(Icons.notifications),
              contentPadding: EdgeInsets.zero,
            ),
            const Divider(height: 4),
            SwitchListTile(
              title: const Text('Cobrar mora por atraso'),
              subtitle: const Text('Se aplica al crear prestamos nuevos'),
              value: _settings.lateFeeEnabled,
              onChanged: (v) {
                setState(() {
                  _settings = _settings.copyWith(lateFeeEnabled: v);
                });
              },
              secondary: const Icon(Icons.gavel),
              contentPadding: EdgeInsets.zero,
            ),
            if (_settings.lateFeeEnabled)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _lateFeeRateController,
                        decoration: const InputDecoration(
                          labelText: 'Mora (%)',
                          suffixText: '/ periodo',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          final p = double.tryParse(t.replaceAll(',', '.'));
                          if (p == null || p < 0) return 'Invalido';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lateFeeGraceController,
                        decoration: const InputDecoration(
                          labelText: 'Dias de gracia',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRespaldoSection(ThemeData theme) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.backup),
        title: const Text('Respaldo'),
        subtitle: const Text('Administrar respaldos de datos'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(context, '/backup'),
      ),
    );
  }

  Widget _buildCuentaSection(ThemeData theme, AuthNotifier authNotifier) {
    final isSignedIn = authNotifier.isSignedInState.valueOrNull ?? false;
    final userEmail = authNotifier.userEmail.valueOrNull;
    final userName = authNotifier.userName.valueOrNull;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_circle,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Cuenta',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (isSignedIn) ...[
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName ?? 'Usuario',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (userEmail != null)
                          Text(
                            userEmail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final result = await authNotifier.signOut();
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
                        const SnackBar(content: Text('Sesion cerrada')),
                      );
                    },
                  );
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Cerrar Sesion'),
              ),
            ] else ...[
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Inicia sesion con Google para habilitar respaldos en la nube',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  debugPrint('=== Iniciando sesión con Google ===');
                  final result = await authNotifier.signIn();
                  result.fold(
                    (failure) {
                      debugPrint('=== Error al iniciar sesión ===');
                      debugPrint('Mensaje: ${failure.message}');
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: ${failure.message}'),
                          backgroundColor: Colors.red,
                          duration: const Duration(seconds: 5),
                        ),
                      );
                    },
                    (_) {
                      if (!mounted) return;
                      ref.read(backupProvider).loadHistory();
                    },
                  );
                },
                icon: const Icon(Icons.login, size: 18),
                label: const Text('Iniciar Sesion con Google'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAcercaDeSection(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Acerca de',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _aboutRow(theme, 'Aplicacion', AppConstants.appName),
            _aboutRow(theme, 'Version', AppConstants.appVersion),
            const Divider(height: 16),
            _aboutRow(theme, 'Desarrollado por', 'YerTech'),
            const SizedBox(height: 4),
            InkWell(
              onTap: () {},
              child: Row(
                children: [
                  Icon(
                    Icons.camera_alt,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '@yertech',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aboutRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
