class UserModel {
  final String id;
  final String username;
  final String email;
  final String password;
  final int points;
  final int lifetimePoints;
  final String rank; // Başlangıç, Demir, Bronz, Gümüş, Altın, VIP
  final bool isVip;
  final int streakDays; // Kaç gün üst üste giriş yaptığı
  final int maxDailyExercises; // Kullanıcının günlük yapabileceği maksimum hareket sayısı
  final int maxDailyTimeMinutes; // Kullanıcının günlük yapabileceği maksimum spor süresi (dakika)
  final int primaryColorHex; // Custom Primary Color for theme
  final int secondaryColorHex; // Custom Secondary Color for theme
  final bool isAdmin;
  final bool isBanned;
  final String createdAt;
  final String? photoUrl; // Firebase Storage URL for profile photo

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.password,
    this.points = 0,
    this.lifetimePoints = 0,
    this.rank = 'Başlangıç',
    this.isVip = false,
    this.streakDays = 0,
    this.maxDailyExercises = 5,
    this.maxDailyTimeMinutes = 45,
    this.primaryColorHex = 0xFF4ADE80, // Default Limon Yeşili
    this.secondaryColorHex = 0xFF3B82F6, // Default Neon Mavi
    bool? isAdmin,
    this.isBanned = false,
    this.createdAt = 'Mayıs 2026',
    this.photoUrl,
  }) : isAdmin = isAdmin ?? (email.trim().toLowerCase() == 'admin@gym.com' || email.trim().toLowerCase() == 'admin@gymapp.com' || email.trim().toLowerCase() == 'admin@ggyme.com');

  // Puan arttığında veya rütbe değiştiğinde kullanıcıyı güncellemek için
  UserModel copyWith({
    String? id,
    String? username,
    String? email,
    String? password,
    int? points,
    int? lifetimePoints,
    String? rank,
    bool? isVip,
    int? streakDays,
    int? maxDailyExercises,
    int? maxDailyTimeMinutes,
    int? primaryColorHex,
    int? secondaryColorHex,
    bool? isAdmin,
    bool? isBanned,
    String? createdAt,
    String? photoUrl,
    bool clearPhoto = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
      points: points ?? this.points,
      lifetimePoints: lifetimePoints ?? this.lifetimePoints,
      rank: rank ?? this.rank,
      isVip: isVip ?? this.isVip,
      streakDays: streakDays ?? this.streakDays,
      maxDailyExercises: maxDailyExercises ?? this.maxDailyExercises,
      maxDailyTimeMinutes: maxDailyTimeMinutes ?? this.maxDailyTimeMinutes,
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      secondaryColorHex: secondaryColorHex ?? this.secondaryColorHex,
      isAdmin: isAdmin ?? this.isAdmin,
      isBanned: isBanned ?? this.isBanned,
      createdAt: createdAt ?? this.createdAt,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
    );
  }

  // SharedPreferences'tan gelen JSON verisini modele çevirmek için
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final pts = json['points'] as int? ?? 0;
    final emailStr = json['email'] as String? ?? '';
    final isAdminVal = json['isAdmin'] as bool? ?? (emailStr == 'admin@gym.com' || emailStr == 'admin@gymapp.com' || emailStr == 'admin@ggyme.com');
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String,
      email: emailStr,
      password: json['password'] as String? ?? '',
      points: pts,
      lifetimePoints: json['lifetimePoints'] as int? ?? pts, // Falls back to active points for existing local database entries!
      rank: json['rank'] as String? ?? 'Başlangıç',
      isVip: json['isVip'] as bool? ?? false,
      streakDays: json['streakDays'] as int? ?? 0,
      maxDailyExercises: json['maxDailyExercises'] as int? ?? 5,
      maxDailyTimeMinutes: json['maxDailyTimeMinutes'] as int? ?? 45,
      primaryColorHex: json['primaryColorHex'] as int? ?? 0xFF4ADE80,
      secondaryColorHex: json['secondaryColorHex'] as int? ?? 0xFF3B82F6,
      isAdmin: isAdminVal,
      isBanned: json['isBanned'] as bool? ?? false,
      createdAt: json['createdAt'] as String? ?? 'Mayıs 2026',
      photoUrl: json['photoUrl'] as String?,
    );
  }

  // Modeli veritabanına gönderirken JSON'a çevirmek için
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'password': password,
      'points': points,
      'lifetimePoints': lifetimePoints,
      'rank': rank,
      'isVip': isVip,
      'streakDays': streakDays,
      'maxDailyExercises': maxDailyExercises,
      'maxDailyTimeMinutes': maxDailyTimeMinutes,
      'primaryColorHex': primaryColorHex,
      'secondaryColorHex': secondaryColorHex,
      'isAdmin': isAdmin,
      'isBanned': isBanned,
      'createdAt': createdAt,
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
  }
}