class CompletedSession {
  final String uid;
  final String planId; // ej: "5k-3days"
  final int weekNumber; // 1-12
  final int sessionNumber; // 1-N (dentro de la semana)
  final DateTime completedAt;

  CompletedSession({
    required this.uid,
    required this.planId,
    required this.weekNumber,
    required this.sessionNumber,
    required this.completedAt,
  });

  Map<String, dynamic> toFirestore() => {
    'uid': uid,
    'planId': planId,
    'weekNumber': weekNumber,
    'sessionNumber': sessionNumber,
    'completedAt': completedAt,
  };

  factory CompletedSession.fromFirestore(Map<String, dynamic> data, String id) {
    return CompletedSession(
      uid: data['uid'] ?? '',
      planId: data['planId'] ?? '',
      weekNumber: data['weekNumber'] ?? 0,
      sessionNumber: data['sessionNumber'] ?? 0,
      completedAt: (data['completedAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }
}
