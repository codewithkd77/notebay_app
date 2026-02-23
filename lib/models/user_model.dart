class UserModel {
  final String id;
  final String name;
  final String email;
  final String? profilePicture;
  final String? profilePictureUrl;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.profilePicture,
    this.profilePictureUrl,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      profilePicture: json['profile_picture'] as String?,
      profilePictureUrl: json['profile_picture_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'profile_picture': profilePicture,
        'profile_picture_url': profilePictureUrl,
        'created_at': createdAt?.toIso8601String(),
      };
}
