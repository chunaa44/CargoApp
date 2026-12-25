import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/validators.dart';
import '../models/app_user.dart';
import 'user_repository.dart';

class AuthRepository {
  final FirebaseAuth auth;
  final FirebaseFirestore store;
  final UserRepository users;
  AuthRepository(this.auth, this.store, this.users);

  static String emailFor(String phone) {
    if (!Validators.isPhone(phone)) {
      throw const FormatException('Invalid phone');
    }
    return '$phone@cargo.invalid';
  }

  Future<AppUser> _profile(User account, [String? name]) async {
    final phone = account.email?.split('@').first ?? '';
    if (emailFor(phone) != account.email) {
      throw const FormatException('Invalid account');
    }
    final ref = store.collection('users').doc(account.uid);
    // Recover an interrupted registration without overwriting existing roles.
    final user = await store.runTransaction((txn) async {
      final data = (await txn.get(ref)).data();
      if (data == null) {
        final created = AppUser(
          name: name ?? account.displayName ?? phone,
          id: account.uid,
          phone: phone,
        );
        txn.set(ref, created.toMap());
        return created;
      }
      final profile = AppUser.fromMap(data);
      if (profile.id != account.uid || profile.phone != phone) {
        throw StateError('Profile mismatch');
      }
      return profile;
    });
    await users.save(user);
    return user;
  }

  Future<AppUser?> restore() async {
    final account = await auth.authStateChanges().first;
    return account == null ? null : _profile(account);
  }

  Future<AppUser> register(String phone, String password, String name) async {
    if (!Validators.isPassword(password)) {
      throw const FormatException('Invalid password');
    }
    if (name.trim().isEmpty) throw const FormatException();
    final result = await auth.createUserWithEmailAndPassword(
      email: emailFor(phone),
      password: password,
    );
    await result.user!.updateDisplayName(name.trim());
    return _profile(result.user!, name.trim());
  }

  Future<AppUser> login(String phone, String password) async {
    if (!Validators.isPassword(password)) {
      throw const FormatException('Invalid password');
    }
    final result = await auth.signInWithEmailAndPassword(
      email: emailFor(phone),
      password: password,
    );
    return _profile(result.user!);
  }

  Future<void> logout() => auth.signOut();
}
