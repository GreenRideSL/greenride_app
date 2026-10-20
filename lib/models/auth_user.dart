enum UserRole {
  rider,
  provider,
  admin;

  static UserRole fromApi(Object? value) => switch (value?.toString()) {
    'admin' => UserRole.admin,
    'provider' => UserRole.provider,
    _ => UserRole.rider,
  };

  String get apiValue => name;

  String get label => switch (this) {
    rider => 'Rider',
    provider => 'Provider',
    admin => 'Admin',
  };

  bool get canManageShop => this == UserRole.provider || this == UserRole.admin;
  bool get canManageUsers => this == UserRole.admin;
  bool get canManageReservations => this == UserRole.provider || this == UserRole.admin;
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.role = UserRole.rider,
    this.avatarUrl,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final String? avatarUrl;

  factory AuthUser.fromJson(Object? value) {
    if (value is Map &&
        value['id'] is int &&
        value['name'] is String &&
        value['email'] is String) {
      return AuthUser(
        id: value['id'] as int,
        name: value['name'] as String,
        email: value['email'] as String,
        role: UserRole.fromApi(value['role']),
        avatarUrl: value['avatar_url'] as String?,
      );
    }
    throw const FormatException('Invalid user response');
  }
}
