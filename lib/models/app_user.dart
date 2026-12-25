import '../core/validators.dart';
import 'user_role.dart';

class AppUser {
  final String id;
  final String name;
  final String phone;
  final UserRole role;

  AppUser({
    this.name = "",
    required this.id,
    required this.phone,
    this.role = UserRole.user,
  }) {
    if (!Validators.isPhone(phone)) {
      throw FormatException('Invalid phone number');
    }
  }

  factory AppUser.fromMap(Map<String, Object?> row) => AppUser(
    name: row['name'] as String? ?? '',
    id: row['id'] as String,
    phone: row['phone'] as String,
    role: UserRole.values.byName(row['role'] as String),
  );
  Map<String, Object?> toMap() => {
    'name': name,
    'id': id,
    'phone': phone,
    'role': role.name,
  };
}
