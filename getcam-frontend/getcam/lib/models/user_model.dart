class User {
  final int idUser;
  final String username;
  final String email;
  final String role;

  User({
    required this.idUser,
    required this.username,
    required this.email,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      idUser: json['id_user'] as int,
      username: json['username'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_user': idUser,
      'username': username,
      'email': email,
      'role': role,
    };
  }
}

class AuthResponse {
  final String message;
  final String? token;
  final User? user;
  final int? statusCode;

  AuthResponse({
    required this.message,
    this.token,
    this.user,
    this.statusCode,
  });

  bool get isSuccess => statusCode != null && statusCode! >= 200 && statusCode! < 300;

  factory AuthResponse.fromJson(
    Map<String, dynamic> json, {
    int? statusCode,
  }) {
    return AuthResponse(
      message: json['message'] as String? ?? 'Terjadi kesalahan',
      token: json['token'] as String?,
      user: json['user'] != null
          ? User.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      statusCode: statusCode,
    );
  }
}

/// Respons langkah pertama lupa password (`POST /auth/forgot-password`).
class ForgotPasswordResponse {
  final String message;

  /// Nomor HP tersamar, mis. `0812******88`.
  final String? phoneHint;
  final int? statusCode;

  const ForgotPasswordResponse({
    required this.message,
    this.phoneHint,
    this.statusCode,
  });

  bool get isSuccess =>
      statusCode != null && statusCode! >= 200 && statusCode! < 300;
}