/// Utilisateur connecté, tel que renvoyé par `/auth/me` et `/auth/register`.
class User {
  const User({required this.id, required this.email});

  final int id;
  final String email;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num).toInt(),
        email: json['email'] as String,
      );

  @override
  bool operator ==(Object other) => other is User && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);
}
