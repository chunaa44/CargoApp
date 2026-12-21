import '../core/validators.dart';
import 'user_role.dart';

class AppUser {
  final String id;
  final String phone;
  final UserRole role;

  AppUser({required this.id, required this.phone, this.role = UserRole.user}) {
    if (!Validators.isPhone(phone)) {
      throw FormatException('Invalid phone number');
    }
  }

  factory AppUser.fromMap(Map<String, Object?> row) => AppUser(
    id: row['id'] as String,
    phone: row['phone'] as String,
    role: UserRole.values.byName(row['role'] as String),
  );
  Map<String, Object?> toMap() => {'id': id, 'phone': phone, 'role': role.name};
}
