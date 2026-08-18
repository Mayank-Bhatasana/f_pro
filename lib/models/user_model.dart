class UserModel {
  final String name;
  final String email;
  final String age;
  final String city;
  final String about;
  final String? photoPath;
  final bool isFavorite;

  UserModel({
    required this.name,
    required this.email,
    required this.age,
    required this.city,
    required this.about,
    this.photoPath,
    this.isFavorite = false,
  });

  Map<String, String> toMap() {
    return {
      'name': name,
      'email': email,
      'age': age,
      'city': city,
      'about': about,
      'photo': photoPath ?? '',
      'favorite': isFavorite ? '1' : '0',
    };
  }

  factory UserModel.fromMap(Map<String, String> map) {
    return UserModel(
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      age: map['age'] ?? '',
      city: map['city'] ?? '',
      about: map['about'] ?? '',
      photoPath: (map['photo'] ?? '').isEmpty ? null : map['photo'],
      isFavorite: map['favorite'] == '1',
    );
  }

  UserModel copyWith({bool? isFavorite}) {
    return UserModel(
      name: name,
      email: email,
      age: age,
      city: city,
      about: about,
      photoPath: photoPath,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
