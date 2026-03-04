class User {
  final String userId;
  final String userName;
  final String jwtToken;

  User({
    required this.userId,
    required this.userName,
    required this.jwtToken,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: json['user_id'] ?? '',
      userName: json['user_name'] ?? '',
      jwtToken: json['jwt_token'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'user_name': userName,
      'jwt_token': jwtToken,
    };
  }
}
