import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/training_session.dart';

/// Servicio CRUD para sesiones de entrenamiento usando Firestore
class TrainingSessionService {
  final FirebaseFirestore _db;

  TrainingSessionService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  // Referencia tipada a la colección
  CollectionReference<Map<String, dynamic>> _col(String userId) =>
      _db.collection('users').doc(userId).collection('training_sessions');

  // ── CREATE ────────────────────────────────────────────────────────────────

  /// Crea un nuevo registro de entrenamiento en Firestore.
  /// Retorna el [TrainingSession] con el ID asignado por Firestore.
  Future<TrainingSession> createSession(TrainingSession session) async {
    try {
      final docRef = await _col(session.userId).add(session.toFirestore());
      return session.copyWith(id: docRef.id);
    } on FirebaseException catch (e) {
      throw TrainingServiceException('Error al crear sesión: ${e.message}');
    }
  }

  // ── READ ──────────────────────────────────────────────────────────────────

  /// Retorna un [Stream] en tiempo real de todas las sesiones del usuario,
  /// ordenadas por fecha descendente.
  Stream<List<TrainingSession>> watchSessions(String userId) {
    return _col(userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TrainingSession.fromFirestore(doc))
            .toList());
  }

  /// Obtiene las últimas [limit] sesiones (one-shot, no stream).
  Future<List<TrainingSession>> getRecentSessions(
    String userId, {
    int limit = 5,
  }) async {
    try {
      final snap = await _col(userId)
          .orderBy('date', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map((doc) => TrainingSession.fromFirestore(doc)).toList();
    } on FirebaseException catch (e) {
      throw TrainingServiceException('Error al leer sesiones: ${e.message}');
    }
  }

  /// Obtiene una sesión individual por ID.
  Future<TrainingSession?> getSessionById(String userId, String sessionId) async {
    try {
      final doc = await _col(userId).doc(sessionId).get();
      if (!doc.exists) return null;
      return TrainingSession.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw TrainingServiceException('Error al leer sesión: ${e.message}');
    }
  }

  /// Calcula métricas de resumen semanal para el Dashboard.
  Future<WeeklySummary> getWeeklySummary(String userId) async {
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    try {
      final snap = await _col(userId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      final sessions = snap.docs
          .map((doc) => TrainingSession.fromFirestore(doc))
          .toList();

      return WeeklySummary.fromSessions(sessions);
    } on FirebaseException catch (e) {
      throw TrainingServiceException('Error al obtener resumen: ${e.message}');
    }
  }

  // ── UPDATE ────────────────────────────────────────────────────────────────

  /// Actualiza un registro existente. El [session] debe tener un [id] válido.
  Future<void> updateSession(TrainingSession session) async {
    if (session.id == null) {
      throw TrainingServiceException('No se puede actualizar: ID nulo.');
    }
    try {
      await _col(session.userId)
          .doc(session.id)
          .update(session.toFirestore());
    } on FirebaseException catch (e) {
      throw TrainingServiceException('Error al actualizar sesión: ${e.message}');
    }
  }

  // ── DELETE ────────────────────────────────────────────────────────────────

  /// Elimina permanentemente una sesión de entrenamiento.
  Future<void> deleteSession(String userId, String sessionId) async {
    try {
      await _col(userId).doc(sessionId).delete();
    } on FirebaseException catch (e) {
      throw TrainingServiceException('Error al eliminar sesión: ${e.message}');
    }
  }
}

// ── Modelos auxiliares ────────────────────────────────────────────────────────

/// Resumen semanal calculado del lado del cliente
class WeeklySummary {
  final int totalSessions;
  final int totalDistanceMeters;
  final Duration totalTime;
  final double averageSwolfScore;

  const WeeklySummary({
    required this.totalSessions,
    required this.totalDistanceMeters,
    required this.totalTime,
    required this.averageSwolfScore,
  });

  factory WeeklySummary.fromSessions(List<TrainingSession> sessions) {
    if (sessions.isEmpty) {
      return const WeeklySummary(
        totalSessions: 0,
        totalDistanceMeters: 0,
        totalTime: Duration.zero,
        averageSwolfScore: 0,
      );
    }

    final totalDist = sessions.fold(0, (sum, s) => sum + s.totalDistanceMeters);
    final totalSecs = sessions.fold(0, (sum, s) => sum + s.time.inSeconds);
    final swolfScores =
        sessions.where((s) => s.swolfScore != null).map((s) => s.swolfScore!);
    final avgSwolf = swolfScores.isEmpty
        ? 0.0
        : swolfScores.reduce((a, b) => a + b) / swolfScores.length;

    return WeeklySummary(
      totalSessions: sessions.length,
      totalDistanceMeters: totalDist,
      totalTime: Duration(seconds: totalSecs),
      averageSwolfScore: avgSwolf,
    );
  }
}

/// Excepción personalizada del servicio
class TrainingServiceException implements Exception {
  final String message;
  const TrainingServiceException(this.message);

  @override
  String toString() => 'TrainingServiceException: $message';
}
