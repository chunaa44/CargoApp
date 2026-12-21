import 'package:flutter/foundation.dart';

import '../models/cargo.dart';
import '../repositories/cargo_repository.dart';

class CargoProvider extends ChangeNotifier {
  final CargoRepository? _repository;
  CargoProvider([this._repository]);
  List<Cargo> _items = [];
  List<Cargo> get items => List.unmodifiable(_items);
  String? _owner;
  bool failed = false;
  int _revision = 0;

  void setOwner(String? id) {
    if (id == _owner) return;
    _owner = id;
    _items = [];
    failed = false;
    _revision++;
    if (id != null && _repository != null) _load(id, _revision);
  }

  Future<void> _load(String id, int revision) async {
    try {
      final items = await _repository!.forUser(id);
      if (revision != _revision) return;
      _items = items;
    } catch (_) {
      if (revision != _revision) return;
      failed = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _revision++;
    super.dispose();
  }

  Future<void> add(Cargo cargo) {
    if (_repository != null) {
      if (cargo.userId != _owner) throw StateError('Wrong owner');
      return _save(_repository.create(cargo));
    }
    _items.add(cargo);
    notifyListeners();
    return Future.value();
  }

  Future<void> delete(Cargo cargo) {
    if (!cargo.canDelete) {
      throw StateError('Only registered cargo can be deleted');
    }
    if (_repository != null) {
      if (!_items.contains(cargo)) throw StateError('Unknown cargo');
      return _save(_repository.delete(cargo.id));
    }
    if (_items.remove(cargo)) notifyListeners();
    return Future.value();
  }

  Future<void> _save(Future<void> operation) async {
    final id = _owner!;
    await operation;
    if (_owner == id) {
      failed = false;
      await _load(id, ++_revision);
    }
  }
}
