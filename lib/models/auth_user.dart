/// The API returns only these three user fields.
class AuthUser {
  const AuthUser({required this.id, required this.name, required this.email});

  final int id;
  final String name;
  final String email;

  factory AuthUser.fromJson(Object? value) {
    if (value case {'id': int id, 'name': String name, 'email': String email}) {
      return AuthUser(id: id, name: name, email: email);
    }
    throw const FormatException('Invalid user response');
  }
}
