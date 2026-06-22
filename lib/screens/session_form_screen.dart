import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/training_bloc.dart';
import '../models/training_session.dart';

/// Pantalla 3: Registro / Edición de Sesión de Entrenamiento
/// - Si [session] es null → modo CREAR
/// - Si [session] tiene valor → modo EDITAR
class SessionFormScreen extends StatefulWidget {
  final String userId;
  final TrainingSession? session; // null = crear nuevo

  const SessionFormScreen({
    super.key,
    required this.userId,
    this.session,
  });

  @override
  State<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends State<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controladores
  late SwimmingStyle _selectedStyle;
  late int _poolLength;
  late TextEditingController _lapsController;
  late TextEditingController _hoursController;
  late TextEditingController _minutesController;
  late TextEditingController _secondsController;
  late TextEditingController _notesController;
  late TextEditingController _swolfController;

  bool get _isEditing => widget.session != null;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    _selectedStyle = s?.style ?? SwimmingStyle.freestyle;
    _poolLength = s?.poolLengthMeters ?? 25;
    _lapsController = TextEditingController(text: s?.totalLaps.toString() ?? '');
    _hoursController = TextEditingController(
        text: s != null ? s.time.inHours.toString() : '0');
    _minutesController = TextEditingController(
        text: s != null ? (s.time.inMinutes % 60).toString() : '');
    _secondsController = TextEditingController(
        text: s != null ? (s.time.inSeconds % 60).toString() : '');
    _notesController = TextEditingController(text: s?.technicalNotes ?? '');
    _swolfController = TextEditingController(
        text: s?.swolfScore?.toString() ?? '');
  }

  @override
  void dispose() {
    _lapsController.dispose();
    _hoursController.dispose();
    _minutesController.dispose();
    _secondsController.dispose();
    _notesController.dispose();
    _swolfController.dispose();
    super.dispose();
  }

  Duration get _parsedTime {
    final h = int.tryParse(_hoursController.text) ?? 0;
    final m = int.tryParse(_minutesController.text) ?? 0;
    final s = int.tryParse(_secondsController.text) ?? 0;
    return Duration(hours: h, minutes: m, seconds: s);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final session = TrainingSession(
      id: widget.session?.id,
      userId: widget.userId,
      style: _selectedStyle,
      poolLengthMeters: _poolLength,
      time: _parsedTime,
      totalLaps: int.parse(_lapsController.text),
      technicalNotes:
          _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      date: widget.session?.date ?? DateTime.now(),
      swolfScore: int.tryParse(_swolfController.text),
    );

    if (_isEditing) {
      context.read<TrainingBloc>().add(EditSession(session));
    } else {
      context.read<TrainingBloc>().add(AddSession(session));
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Sesión' : 'Nueva Sesión'),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
      body: BlocListener<TrainingBloc, TrainingState>(
        listener: (context, state) {
          if (state is TrainingError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: colorScheme.error,
              ),
            );
          }
        },
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Estilo ──────────────────────────────────────────────────
              _SectionLabel('Estilo de natación'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: SwimmingStyle.values.map((style) {
                  final selected = _selectedStyle == style;
                  return ChoiceChip(
                    label: Text(style.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedStyle = style),
                    selectedColor: colorScheme.primaryContainer,
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ── Longitud de alberca ──────────────────────────────────────
              _SectionLabel('Longitud de alberca'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 25, label: Text('25 m')),
                  ButtonSegment(value: 50, label: Text('50 m')),
                ],
                selected: {_poolLength},
                onSelectionChanged: (val) =>
                    setState(() => _poolLength = val.first),
              ),
              const SizedBox(height: 20),

              // ── Número de largos ─────────────────────────────────────────
              _SectionLabel('Número de largos'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _lapsController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'Ej. 40',
                  suffixText: 'largos',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Ingresa el número de largos';
                  if ((int.tryParse(v) ?? 0) <= 0) return 'Debe ser mayor a 0';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // ── Tiempo total ─────────────────────────────────────────────
              _SectionLabel('Tiempo total de la sesión'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _TimeField(
                    controller: _hoursController,
                    label: 'hh',
                    max: 23,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(':', style: TextStyle(fontSize: 24)),
                  ),
                  _TimeField(
                    controller: _minutesController,
                    label: 'mm',
                    max: 59,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(':', style: TextStyle(fontSize: 24)),
                  ),
                  _TimeField(
                    controller: _secondsController,
                    label: 'ss',
                    max: 59,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── SWOLF Score (opcional) ───────────────────────────────────
              _SectionLabel('SWOLF Score (opcional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _swolfController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'Ej. 42',
                  border: OutlineInputBorder(),
                  helperText: 'Brazadas por largo + segundos por largo',
                ),
              ),
              const SizedBox(height: 20),

              // ── Observaciones técnicas ───────────────────────────────────
              _SectionLabel('Observaciones técnicas'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Notas sobre técnica, sensaciones, objetivos...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 32),

              // ── Botón guardar ────────────────────────────────────────────
              FilledButton.icon(
                onPressed: _submit,
                icon: Icon(_isEditing ? Icons.save : Icons.add),
                label: Text(_isEditing ? 'Guardar cambios' : 'Registrar sesión'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Widgets auxiliares ────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _TimeField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int max;

  const _TimeField({
    required this.controller,
    required this.label,
    required this.max,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          final n = int.tryParse(v ?? '');
          if (n == null || n < 0 || n > max) return '0-$max';
          return null;
        },
      ),
    );
  }
}
