import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../models/cargo.dart';
import '../models/cargo_status.dart';
import '../models/cargo_status_history.dart';
import '../repositories/cargo_repository.dart';

export '../repositories/cargo_repository.dart' show DuplicateCode;

class CargoProvider extends ChangeNotifier {
  final CargoRepository? _repository;
  CargoProvider([this._repository]);
  AppUser? _user;
  bool get admin => _user?.role == UserRole.admin;
  List<Cargo> _items = [];
  List<Cargo> get items => List.unmodifiable(_items);
  int get total => _items
      .where((c) => c.status != CargoStatus.delivered)
      .fold(0, (sum, c) => sum + (c.priceMnt ?? 0));
  Map<String, String> _names = {};
  String? name(Cargo c) => _names[c.userId];
  Map<String, String> _phones = {};
  String? phone(Cargo c) => _phones[c.userId];
  bool loading = false, failed = false, saving = false;
  int _revision = 0;

  List<Cargo> filter(String query, CargoStatus? status) {
    final term = query.trim().toUpperCase();
    return _items
        .where(
          (c) =>
              (status == null || status == c.status) &&
              (c.trackingCode.contains(term) ||
                  (phone(c)?.contains(term) ?? false)),
        )
        .toList();
  }

  void setSession(AppUser? user) {
    if (identical(user, _user)) return;
    _user = user;
    _revision++;
    _items = [];
    _names = {};
    _phones = {};
    saving = failed = loading = false;
    if (user != null && _repository != null) _load();
    notifyListeners();
  }

  Future<void> retry() async {
    final pending = _load();
    notifyListeners();
    await pending;
  }

  Future<void> _load() async {
    final token = ++_revision;
    loading = true;
    failed = false;
    try {
      if (admin) {
        final rows = await _repository!.withOwners();
        if (token != _revision) return;
        _items = [for (final row in rows) row.cargo];
        _names = {
          for (final row in rows)
            row.cargo.userId: row.name.isEmpty ? "Нэр бүртгээгүй" : row.name,
        };
        _phones = {for (final row in rows) row.cargo.userId: row.phone};
      } else {
        final rows = await _repository!.forUser(_user!.id);
        if (token != _revision) return;
        _items = rows;
      }
    } catch (_) {
      if (token != _revision) return;
      failed = true;
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _revision++;
    _user = null;
    super.dispose();
  }

  void _check(Cargo c, {required bool asAdmin}) {
    if (_user == null ||
        admin != asAdmin ||
        !_items.contains(c) ||
        (!admin && c.userId != _user!.id)) {
      throw StateError('Access denied');
    }
  }

  Future<List<CargoStatusHistory>> history(Cargo c) {
    _check(c, asAdmin: admin);
    return _repository!.history(c.id);
  }

  Future<void> register(String code, [String description = ""]) {
    if (_user == null || admin) throw StateError('User required');
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return add(
      Cargo(
        id: id,
        userId: _user!.id,
        description: description,
        trackingCode: code,
      ),
    );
  }

  Future<void> add(Cargo c) {
    if (_repository == null && _user == null) {
      _items.add(c);
      notifyListeners();
      return Future.value();
    }
    if (admin || c.userId != _user?.id) throw StateError('Wrong owner');
    return _save(() => _repository!.create(c));
  }

  Future<void> delete(Cargo c) {
    if (!c.canDelete) throw StateError('Cannot delete');
    if (_repository == null && _user == null) {
      if (_items.remove(c)) notifyListeners();
      return Future.value();
    }
    _check(c, asAdmin: false);
    return _save(() => _repository!.delete(c.id, owner: _user!.id));
  }

  Future<void> edit(Cargo c, String code, [String? description]) {
    _check(c, asAdmin: false);
    return _save(
      () => _repository!.editTrackingCode(
        c.id,
        code,
        description: description,
        owner: _user!.id,
      ),
    );
  }

  Future<void> weigh(Cargo c, double kg) {
    _check(c, asAdmin: true);
    return _save(() => _repository!.registerWeight(c.id, kg));
  }

  Future<void> advance(Cargo c) {
    _check(c, asAdmin: true);
    if (!c.canAdvance) throw StateError('Cannot advance');
    return _save(() => _repository!.advanceTo(c.id, c.status.next!));
  }

  Future<void> _save(Future<void> Function() write) async {
    if (saving || loading || failed) throw StateError('Unavailable');
    final session = _user;
    saving = true;
    notifyListeners();
    try {
      await write();
      if (session == _user) await _load();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError('cargo.tracking_code')) {
        throw DuplicateCode();
      }
      rethrow;
    } finally {
      if (session == _user) {
        saving = false;
        notifyListeners();
      }
    }
  }
}
