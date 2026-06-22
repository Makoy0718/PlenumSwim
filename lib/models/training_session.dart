import 'package:cloud_firestore/cloud_firestore.dart';

/// Estilos de natación disponibles
enum SwimmingStyle {
  freestyle('Libre'),
  backstroke('Dorso'),
  breaststroke('Pecho'),
  butterfly('Mariposa'),
  medley('Combinado');

  final String label;
  const SwimmingStyle(this.label);

  static SwimmingStyle fromString(String value) {
    return SwimmingStyle.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SwimmingStyle.freestyle,
    );
  }
}

/// Modelo principal de una sesión de entrenamiento
class TrainingSession {
  final String? id;
  final String userId;
  final SwimmingStyle style;
  final int poolLengthMeters; // 25 o 50 metros
  final Duration time; // Tiempo total de la sesión
  final int totalLaps; // Número de largos
  final String? technicalNotes; // Observaciones técnicas
  final DateTime date;
  final int? swolfScore; // Stroke + Time per length (métrica clave)

  const TrainingSession({
    this.id,
    required this.userId,
    required this.style,
    required this.poolLengthMeters,
    required this.time,
    required this.totalLaps,
    this.technicalNotes,
    required this.date,
    this.swolfScore,
  });

  /// Distancia total en metros
  int get totalDistanceMeters => totalLaps * poolLengthMeters;

  /// Ritmo promedio por 100m en segundos
  double get averagePacePer100m {
    if (totalDistanceMeters == 0) return 0;
    return (time.inSeconds / totalDistanceMeters) * 100;
  }

  /// Calcula el SWOLF score si se proporcionan las brazadas
  static int calculateSwolf(int strokesPerLap, int secondsPerLap) {
    return strokesPerLap + secondsPerLap;
  }

  // ── Serialización / Deserialización ──────────────────────────────────────

  factory TrainingSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TrainingSession(
      id: doc.id,
      userId: data['userId'] as String,
      style: SwimmingStyle.fromString(data['style'] as String),
      poolLengthMeters: data['poolLengthMeters'] as int,
      time: Duration(seconds: data['timeInSeconds'] as int),
      totalLaps: data['totalLaps'] as int,
      technicalNotes: data['technicalNotes'] as String?,
      date: (data['date'] as Timestamp).toDate(),
      swolfScore: data['swolfScore'] as int?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'style': style.name,
      'poolLengthMeters': poolLengthMeters,
      'timeInSeconds': time.inSeconds,
      'totalLaps': totalLaps,
      'technicalNotes': technicalNotes,
      'date': Timestamp.fromDate(date),
      'swolfScore': swolfScore,
      'totalDistanceMeters': totalDistanceMeters,
      'averagePacePer100m': averagePacePer100m,
    };
  }

  TrainingSession copyWith({
    String? id,
    String? userId,
    SwimmingStyle? style,
    int? poolLengthMeters,
    Duration? time,
    int? totalLaps,
    String? technicalNotes,
    DateTime? date,
    int? swolfScore,
  }) {
    return TrainingSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      style: style ?? this.style,
      poolLengthMeters: poolLengthMeters ?? this.poolLengthMeters,
      time: time ?? this.time,
      totalLaps: totalLaps ?? this.totalLaps,
      technicalNotes: technicalNotes ?? this.technicalNotes,
      date: date ?? this.date,
      swolfScore: swolfScore ?? this.swolfScore,
    );
  }

  @override
  String toString() =>
      'TrainingSession(id: $id, style: ${style.label}, '
      'distance: ${totalDistanceMeters}m, date: $date)';
}
