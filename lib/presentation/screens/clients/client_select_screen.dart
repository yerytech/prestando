import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/domain/entities/client.dart';
import 'package:prestando/presentation/providers/client_providers.dart';

class ClientSelectScreen extends ConsumerStatefulWidget {
  const ClientSelectScreen({super.key});

  @override
  ConsumerState<ClientSelectScreen> createState() => _ClientSelectScreenState();
}

class _ClientSelectScreenState extends ConsumerState<ClientSelectScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(clientListProvider.notifier).loadClients();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      ref.read(clientListProvider.notifier).loadClients();
    } else {
      ref.read(clientListProvider.notifier).searchClients(query);
    }
  }

  Future<void> _createClient() async {
    final result = await Navigator.pushNamed(context, '/client/new');
    if (result is Client && mounted) {
      Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clientsAsync = ref.watch(clientListProvider).clientsState;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar Cliente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, cedula o telefono...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(child: _buildBody(theme, clientsAsync)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createClient,
        icon: const Icon(Icons.person_add),
        label: const Text('Nuevo Cliente'),
      ),
    );
  }

  Widget _buildBody(ThemeData theme, AsyncValue<List<Client>> clientsAsync) {
    return clientsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48,
                color: theme.colorScheme.error),
            const SizedBox(height: 8),
            Text('Error: $err'),
          ],
        ),
      ),
      data: (clients) {
        if (clients.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off, size: 48,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                const SizedBox(height: 12),
                Text('No se encontraron clientes',
                    style: theme.textTheme.bodyLarge),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: clients.length,
          itemBuilder: (context, index) {
            final client = clients[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    '${client.nombre[0]}${client.apellido[0]}',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(client.nombreCompleto,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (client.cedula.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.badge, size: 14,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 4),
                          Text(client.cedula),
                        ],
                      ),
                    if (client.telefono.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.phone, size: 14,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 4),
                          Text(client.telefono),
                        ],
                      ),
                  ],
                ),
                trailing: Icon(Icons.check_circle_outline,
                    color: theme.colorScheme.primary),
                onTap: () => Navigator.pop(context, client),
              ),
            );
          },
        );
      },
    );
  }
}
