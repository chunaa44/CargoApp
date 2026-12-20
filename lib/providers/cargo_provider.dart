import 'package:flutter/foundation.dart';

import '../models/cargo.dart';

class CargoProvider extends ChangeNotifier {
  final List<Cargo> _items = [];

  List<Cargo> get items => List.unmodifiable(_items);

  void add(Cargo cargo) {
    _items.add(cargo);
    notifyListeners();
  }

  void delete(Cargo cargo) {
    if (!cargo.canDelete) {
      throw StateError('Only registered cargo can be deleted');
    }
    if (_items.remove(cargo)) notifyListeners();
  }
}
