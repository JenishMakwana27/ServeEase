class UserEntity {
  final String id;
  final String phone;
  final String? name;
  final String? email;
  final String role; // 'customer', 'provider', 'none'

  const UserEntity({
    required this.id,
    required this.phone,
    this.name,
    this.email,
    required this.role,
  });
}
