class UserModel {
  const UserModel({
    required this.email,
    required this.password,
    this.token,
    this.name,
    this.id,
  });

  final String email;
  final String password;
  final String? token;
  final String? name;
  final String? id;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final userData = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : data;

    return UserModel(
      email: userData['email'] as String? ?? json['email'] as String? ?? '',
      password: data['password'] as String? ??
          json['password'] as String? ??
          '',
      token: data['token'] as String? ??
          data['access_token'] as String? ??
          json['token'] as String? ??
          json['access_token'] as String?,
      name: userData['name'] as String? ??
          userData['nama'] as String? ??
          userData['username'] as String? ??
          json['name'] as String? ??
          json['nama'] as String? ??
          json['username'] as String?,
      id: (userData['id'] ?? json['id'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'email': email, 'password': password};
  }
}