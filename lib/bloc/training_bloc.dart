import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/training_session.dart';
import '../services/training_session_service.dart';

// ── Events ────────────────────────────────────────────────────────────────────

abstract class TrainingEvent {}

class LoadSessions extends TrainingEvent {
  final String userId;
  LoadSessions(this.userId);
}

class AddSession extends TrainingEvent {
  final TrainingSession session;
  AddSession(this.session);
}

class EditSession extends TrainingEvent {
  final TrainingSession session;
  EditSession(this.session);
}

class DeleteSession extends TrainingEvent {
  final String userId;
  final String sessionId;
  DeleteSession(this.userId, this.sessionId);
}

class _SessionsUpdated extends TrainingEvent {
  final List<TrainingSession> sessions;
  _SessionsUpdated(this.sessions);
}

// ── States ────────────────────────────────────────────────────────────────────

abstract class TrainingState {}

class TrainingInitial extends TrainingState {}

class TrainingLoading extends TrainingState {}

class TrainingLoaded extends TrainingState {
  final List<TrainingSession> sessions;
  final WeeklySummary summary;

  TrainingLoaded({required this.sessions, required this.summary});

  TrainingLoaded copyWith({
    List<TrainingSession>? sessions,
    WeeklySummary? summary,
  }) {
    return TrainingLoaded(
      sessions: sessions ?? this.sessions,
      summary: summary ?? this.summary,
    );
  }
}

class TrainingOperationSuccess extends TrainingState {
  final String message;
  final List<TrainingSession> sessions;
  final WeeklySummary summary;

  TrainingOperationSuccess({
    required this.message,
    required this.sessions,
    required this.summary,
  });
}

class TrainingError extends TrainingState {
  final String message;
  TrainingError(this.message);
}

// ── BLoC ──────────────────────────────────────────────────────────────────────

class TrainingBloc extends Bloc<TrainingEvent, TrainingState> {
  final TrainingSessionService _service;
  StreamSubscription<List<TrainingSession>>? _sessionsSub;

  TrainingBloc({required TrainingSessionService service})
      : _service = service,
        super(TrainingInitial()) {
    on<LoadSessions>(_onLoadSessions);
    on<_SessionsUpdated>(_onSessionsUpdated);
    on<AddSession>(_onAddSession);
    on<EditSession>(_onEditSession);
    on<DeleteSession>(_onDeleteSession);
  }

  // Suscribe al stream en tiempo real de Firestore
  Future<void> _onLoadSessions(
    LoadSessions event,
    Emitter<TrainingState> emit,
  ) async {
    emit(TrainingLoading());
    await _sessionsSub?.cancel();
    _sessionsSub = _service.watchSessions(event.userId).listen(
      (sessions) => add(_SessionsUpdated(sessions)),
      onError: (e) => add(_SessionsUpdated([])),
    );
  }

  Future<void> _onSessionsUpdated(
    _SessionsUpdated event,
    Emitter<TrainingState> emit,
  ) async {
    final summary = WeeklySummary.fromSessions(
      event.sessions
          .where((s) =>
              s.date.isAfter(DateTime.now().subtract(const Duration(days: 7))))
          .toList(),
    );
    emit(TrainingLoaded(sessions: event.sessions, summary: summary));
  }

  Future<void> _onAddSession(
    AddSession event,
    Emitter<TrainingState> emit,
  ) async {
    try {
      await _service.createSession(event.session);
      // El stream actualizará la UI automáticamente vía _onSessionsUpdated
    } on TrainingServiceException catch (e) {
      emit(TrainingError(e.message));
    }
  }

  Future<void> _onEditSession(
    EditSession event,
    Emitter<TrainingState> emit,
  ) async {
    try {
      await _service.updateSession(event.session);
    } on TrainingServiceException catch (e) {
      emit(TrainingError(e.message));
    }
  }

  Future<void> _onDeleteSession(
    DeleteSession event,
    Emitter<TrainingState> emit,
  ) async {
    try {
      await _service.deleteSession(event.userId, event.sessionId);
    } on TrainingServiceException catch (e) {
      emit(TrainingError(e.message));
    }
  }

  @override
  Future<void> close() {
    _sessionsSub?.cancel();
    return super.close();
  }
}
