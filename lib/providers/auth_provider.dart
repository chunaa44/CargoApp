import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;
  AuthProvider(this._repository);
  AppUser? _user;
  AppUser? get user => _user;
  bool restoring = true;
  bool busy = false;
  String? error;

  Future<void> restore() => _run(_repository.restore);
  Future<void> login(String phone, String password) =>
      _run(() => _repository.login(phone, password));
  Future<void> register(String phone, String password, String name) =>
      _run(() => _repository.register(phone, password, name));
  Future<void> logout() => _run(() async {
    await _repository.logout();
    return null;
  });

  void clearError() {
    error = null;
    notifyListeners();
  }

  Future<void> _run(Future<AppUser?> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      _user = await action();
    } on FirebaseException catch (e) {
      error = switch (e.code) {
        'email-already-in-use' => 'Энэ дугаар бүртгэлтэй байна. Нэвтэрнэ үү.',
        'wrong-password' ||
        'user-not-found' ||
        'invalid-credential' => 'Дугаар эсвэл нууц үг буруу байна.',
        'weak-password' => 'Илүү найдвартай нууц үг сонгоно уу.',
        'too-many-requests' => 'Түр хүлээгээд дахин оролдоно уу.',
        'network-request-failed' ||
        'unavailable' => 'Интернэт холболтоо шалгана уу.',
        'permission-denied' || 'operation-not-allowed' =>
          'Firebase-ийн тохиргоо болон хандах эрхийг шалгана уу.',
        _ => 'Үйлдэл амжилтгүй боллоо. Дахин оролдоно уу.',
      };
    } catch (_) {
      error = 'Бүртгэлийн мэдээллийг шалгаж чадсангүй. Дахин оролдоно уу.';
    } finally {
      restoring = false;
      busy = false;
      notifyListeners();
    }
  }
}
