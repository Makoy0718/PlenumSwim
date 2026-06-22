import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../bloc/training_bloc.dart';
import '../models/training_session.dart';
import 'session_form_screen.dart';

/// Pantalla 4: Histórico y Analíticas
/// - Lista de sesiones con swipe-to-delete
/// - Botón para editar cada sesión
/// - Sección superior con métricas semanales
class HistoryScreen extends StatelessWidget {
  final String userId;

  const HistoryScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        centerTitle: true,
      ),
      body: BlocBuilder<TrainingBloc, TrainingState>(
        builder: (context, state) {
          if (state is TrainingLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is TrainingError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(state.message),
                  TextButton(
                    onPressed: () =>
                        context.read<TrainingBloc>().add(LoadSessions(userId)),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          final sessions = state is TrainingLoaded ? state.sessions : <TrainingSession>[];

          if (sessions.isEmpty) {
            return const _EmptyHistory();
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              return _SessionTile(
                session: session,
                userId: userId,
              );
            },
          );
        },
      ),
    );
  }
}

// ── Tile con swipe-to-delete ──────────────────────────────────────────────────

class _SessionTile extends StatelessWidget {
  final TrainingSession session;
  final String userId;

  const _SessionTile({required this.session, required this.userId});

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar sesión'),
        content: const Text(
          '¿Seguro que quieres eliminar este entrenamiento? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context
                  .read<TrainingBloc>()
                  .add(DeleteSession(userId, session.id!));
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _openEdit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<TrainingBloc>(),
          child: SessionFormScreen(userId: userId, session: session),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateStr = DateFormat('dd MMM yyyy · HH:mm', 'es_MX').format(session.date);

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete_outline, color: colorScheme.onError, size: 28),
      ),
      confirmDismiss: (_) async {
        _confirmDelete(context);
        return false; // La eliminación real ocurre en el diálogo
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          onTap: () => _openEdit(context),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fila superior: estilo + fecha
                Row(
                  children: [
                    _StyleBadge(style: session.style),
                    const Spacer(),
                    Text(dateStr,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colorScheme.outline)),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Icon(Icons.delete_outline,
                          size: 18, color: colorScheme.error),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Eliminar',
                      onPressed: () => _confirmDelete(context),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.edit_outlined,
                        size: 16, color: colorScheme.primary),
                  ],
                ),
                const SizedBox(height: 12),
                // Métricas en fila
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _MetricItem(
                      icon: Icons.pool,
                      label: 'Distancia',
                      value: '${session.totalDistanceMeters} m',
                    ),
                    _MetricItem(
                      icon: Icons.timer_outlined,
                      label: 'Tiempo',
                      value: _formatDuration(session.time),
                    ),
                    _MetricItem(
                      icon: Icons.speed,
                      label: 'Ritmo / 100m',
                      value: _formatPace(session.averagePacePer100m),
                    ),
                    if (session.swolfScore != null)
                      _MetricItem(
                        icon: Icons.analytics_outlined,
                        label: 'SWOLF',
                        value: '${session.swolfScore}',
                      ),
                  ],
                ),
                // Notas técnicas (si existen)
                if (session.technicalNotes != null) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  Text(
                    session.technicalNotes!,
                    style: theme.textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  String _formatPace(double secondsPer100m) {
    if (secondsPer100m <= 0) return '--';
    final m = (secondsPer100m ~/ 60).toString();
    final s = (secondsPer100m % 60).toInt().toString().padLeft(2, '0');
    return "$m'$s\"";
  }
}

// ── Widgets auxiliares ────────────────────────────────────────────────────────

class _StyleBadge extends StatelessWidget {
  final SwimmingStyle style;
  const _StyleBadge({required this.style});

  static const _colors = {
    SwimmingStyle.freestyle: Color(0xFF1565C0),
    SwimmingStyle.backstroke: Color(0xFF00695C),
    SwimmingStyle.breaststroke: Color(0xFF6A1B9A),
    SwimmingStyle.butterfly: Color(0xFFE65100),
    SwimmingStyle.medley: Color(0xFF37474F),
  };

  @override
  Widget build(BuildContext context) {
    final color = _colors[style] ?? Colors.blue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetricItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(height: 2),
        Text(value,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text(label,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.outline)),
      ],
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.pool, size: 72,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('Sin entrenamientos aún',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text('Registra tu primera sesión con el botón +'),
        ],
      ),
    );
  }
}
