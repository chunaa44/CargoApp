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
}
