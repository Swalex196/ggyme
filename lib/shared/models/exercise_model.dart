class ExerciseModel {
  final String id;
  final String name;
  final String targetMuscle; // Örn: 'Göğüs', 'Sırt', 'Kol', 'Bacak'
  final String difficulty; // Örn: 'Başlangıç', 'Orta', 'İleri'
  final int pointsAwarded; // Bu hareket tamamlandığında kazanılacak puan
  final String description; // Hareketin ne işe yaradığı
  final String? imageUrl; // Hareketin formunu gösteren görsel/GIF (Opsiyonel)
  final int targetSets; // Performans seti adeti
  final String location; // 'Spor Salonu', 'Ev', 'Her İkisi'
  final List<String> steps; // Adım adım nasıl yapılır

  ExerciseModel({
    required this.id,
    required this.name,
    required this.targetMuscle,
    required this.difficulty,
    required this.pointsAwarded,
    required this.description,
    this.imageUrl,
    this.targetSets = 3,
    this.location = 'Her İkisi',
    this.steps = const [],
  });

  ExerciseModel copyWith({
    String? id,
    String? name,
    String? targetMuscle,
    String? difficulty,
    int? pointsAwarded,
    String? description,
    String? imageUrl,
    int? targetSets,
    String? location,
    List<String>? steps,
  }) {
    return ExerciseModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      difficulty: difficulty ?? this.difficulty,
      pointsAwarded: pointsAwarded ?? this.pointsAwarded,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      targetSets: targetSets ?? this.targetSets,
      location: location ?? this.location,
      steps: steps ?? this.steps,
    );
  }

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      targetMuscle: json['targetMuscle'] as String,
      difficulty: json['difficulty'] as String,
      pointsAwarded: json['pointsAwarded'] as int,
      description: json['description'] as String,
      imageUrl: json['imageUrl'] as String?,
      targetSets: json['targetSets'] as int? ?? 3,
      location: json['location'] as String? ?? 'Her İkisi',
      steps: (json['steps'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'targetMuscle': targetMuscle,
      'difficulty': difficulty,
      'pointsAwarded': pointsAwarded,
      'description': description,
      'imageUrl': imageUrl,
      'targetSets': targetSets,
      'location': location,
      'steps': steps,
    };
  }
}