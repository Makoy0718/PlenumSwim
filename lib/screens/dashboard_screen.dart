import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import '../bloc/training_bloc.dart';
import '../models/training_session.dart';
import '../services/training_session_service.dart';
import 'session_form_screen.dart';
import 'history_screen.dart';

/// Pantalla 2: Dashboard Principal
/// - Resumen semanal (distancia, sesiones, ritmo, SWOLF promedio)
/// - Gráfica de evolución del SWOLF score
/// - FAB para registrar nueva sesión
class DashboardScreen extends StatelessWidget {
  final String userId;

  const DashboardScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('PlenumSwim'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Ver histórico',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<TrainingBloc>(),
                  child: HistoryScreen(userId: userId),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<TrainingBloc>(),
              child: SessionFormScreen(userId: userId),
            ),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nueva sesión'),
      ),
      body: BlocBuilder<TrainingBloc, TrainingState>(
        builder: (context, state) {
          if (state is TrainingLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is TrainingLoaded) {
            return _DashboardBody(
              sessions: state.sessions,
              summary: state.summary,
              userId: userId,
            );
          }

          return const Center(child: Text('Cargando datos...'));
        },
      ),
    );
  }
}

// ── Cuerpo principal ──────────────────────────────────────────────────────────

class _DashboardBody extends StatelessWidget {
  final List<TrainingSession> sessions;
  final WeeklySummary summary;
  final String userId;

  const _DashboardBody({
    required this.sessions,
    required this.summary,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final lastSession = sessions.isNotEmpty ? sessions.first : null;

    return RefreshIndicator(
      onRefresh: () async =>
          context.read<TrainingBloc>().add(LoadSessions(userId)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // ── Header de bienvenida ────────────────────────────────────────
          Text('Resumen semanal',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            summary.totalSessions == 0
                ? 'Aún sin entrenamientos esta semana'
                : '${summary.totalSessions} sesión${summary.totalSessions > 1 ? 'es' : ''} registrada${summary.totalSessions > 1 ? 's' : ''}',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: colorScheme.outline),
          ),
          const SizedBox(height: 16),

          // ── Tarjetas de métricas ────────────────────────────────────────
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _MetricCard(
                icon: Icons.straighten,
                label: 'Distancia',
                value: '${summary.totalDistanceMeters} m',
                color: colorScheme.primary,
              ),
              _MetricCard(
                icon: Icons.timer_outlined,
                label: 'Tiempo total',
                value: _formatDuration(summary.totalTime),
                color: const Color(0xFF00695C),
              ),
              _MetricCard(
                icon: Icons.speed,
                label: 'Ritmo prom.',
                value: lastSession != null
                    ? _formatPace(lastSession.averagePacePer100m)
                    : '--',
                color: const Color(0xFF6A1B9A),
              ),
              _MetricCard(
                icon: Icons.analytics_outlined,
                label: 'SWOLF prom.',
                value: summary.averageSwolfScore > 0
                    ? summary.averageSwolfScore.toStringAsFixed(1)
                    : '--',
                color: const Color(0xFFE65100),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Gráfica de SWOLF ────────────────────────────────────────────
          if (sessions.any((s) => s.swolfScore != null)) ...[
            Text('Evolución SWOLF',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _SwolfChart(sessions: sessions),
            const SizedBox(height: 24),
          ],

          // ── Última sesión ───────────────────────────────────────────────
          if (lastSession != null) ...[
            Text('Última sesión',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _LastSessionCard(session: lastSession),
          ],
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  String _formatPace(double secondsPer100m) {
    if (secondsPer100m <= 0) return '--';
    final m = (secondsPer100m ~/ 60).toString();
    final s = (secondsPer100m % 60).toInt().toString().padLeft(2, '0');
    return "$m'$s\"/100m";
  }
}

// ── Tarjeta de métrica ────────────────────────────────────────────────────────

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 22),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    )),
                Text(label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Gráfica de líneas SWOLF ───────────────────────────────────────────────────

class _SwolfChart extends StatelessWidget {
  final List<TrainingSession> sessions;

  const _SwolfChart({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Solo sesiones con SWOLF, últimas 10, orden cronológico
    final swolfSessions = sessions
        .where((s) => s.swolfScore != null)
        .take(10)
        .toList()
        .reversed
        .toList();

    if (swolfSessions.length < 2) {
      return const SizedBox(
        height: 120,
        child: Center(child: Text('Necesitas más sesiones para ver la gráfica')),
      );
    }

    final spots = swolfSessions.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.swolfScore!.toDouble());
    }).toList();

    final minY = (spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 5)
        .clamp(0.0, double.infinity);
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 5;

    return SizedBox(
      height: 180,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 32),
            ),
            bottomTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: colorScheme.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: colorScheme.primary.withOpacity(0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Card última sesión ────────────────────────────────────────────────────────

class _LastSessionCard extends StatelessWidget {
  final TrainingSession session;

  const _LastSessionCard({required this.session});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(session.style.label),
                  backgroundColor: colorScheme.primaryContainer,
                ),
                const Spacer(),
                Text(
                  '${session.totalDistanceMeters} m · ${session.totalLaps} largos',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (session.technicalNotes != null) ...[
              const SizedBox(height: 8),
              Text(
                session.technicalNotes!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.outline),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
