/// Modelo para representar un usuario de KAIZEN
/// Almacena información del usuario autenticado en Firebase
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String? fitnessGoal; // "Perder peso", "Ganar músculo", etc.
  final String? level; // "Principiante", "Intermedio", "Avanzado"
  final String? selectedTrainingType; // "general", "running", "musculacion"
  final String? selectedPlanId; // ID del plan seleccionado
  final DateTime createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.fitnessGoal,
    this.level,
    this.selectedTrainingType,
    this.selectedPlanId,
    required this.createdAt,
    this.updatedAt,
  });

  /// Crear UserModel desde datos de Firestore
  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      name: data['name'] ?? 'Usuario',
      email: data['email'] ?? '',
      photoUrl: data['photoUrl'],
      fitnessGoal: data['fitnessGoal'],
      level: data['level'],
      selectedTrainingType: data['selectedTrainingType'],
      selectedPlanId: data['selectedPlanId'],
      createdAt: data['createdAt'] != null
          ? DateTime.parse(data['createdAt'])
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? DateTime.parse(data['updatedAt'])
          : null,
    );
  }

  /// Convertir a Map para guardar en Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'fitnessGoal': fitnessGoal,
      'level': level,
      'selectedTrainingType': selectedTrainingType,
      'selectedPlanId': selectedPlanId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  /// Crear copia con cambios
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoUrl,
    String? fitnessGoal,
    String? level,
    String? selectedTrainingType,
    String? selectedPlanId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      level: level ?? this.level,
      selectedTrainingType: selectedTrainingType ?? this.selectedTrainingType,
      selectedPlanId: selectedPlanId ?? this.selectedPlanId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
