import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_database.dart';
import '../data/marketplace_repository.dart';
import '../models.dart';

class AppState extends ChangeNotifier {
  final MarketplaceRepository _repository =
      MarketplaceRepository(AppDatabase.instance);

  AppUser? user;
  List<Car> cars = [];
  List<AppUser> users = [];
  Set<int> favoriteIds = {};
  Map<String, int> stats = {};
  List<Map<String, Object?>> purchaseRequests = [];
  bool loading = true;
  bool isDark = false;
  String? error;

  Future<void> initialize() async {
    try {
      isDark =
          (await SharedPreferences.getInstance()).getBool('dark_mode') ?? false;
      user = await _repository.restoreSession();
      await refresh();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> setDarkMode(bool value) async {
    isDark = value;
    await (await SharedPreferences.getInstance()).setBool('dark_mode', value);
    notifyListeners();
  }

  Future<void> refresh() async {
    final current = user;
    cars = await _repository.cars(
      ownerId: current?.role == 'seller' ? current!.id : null,
    );
    if (current != null) {
      favoriteIds = await _repository.favorites(current.id);
      if (current.role == 'admin') {
        stats = await _repository.statistics();
        users = await _repository.users();
        purchaseRequests = await _repository.requests(current.id, admin: true);
      } else if (current.role == 'seller') {
        purchaseRequests = await _repository.requests(current.id);
      } else {
        purchaseRequests =
            await _repository.requests(current.id, asBuyer: true);
      }
    }
    notifyListeners();
  }

  Future<void> login(String email, String password, bool remember) async {
    user = await _repository.login(email, password, remember);
    await refresh();
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
    String? photoPath,
  }) async {
    user = await _repository.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
      role: role,
      photoPath: photoPath,
    );
    await refresh();
  }

  Future<void> logout() async {
    await _repository.logout();
    user = null;
    cars = [];
    favoriteIds = {};
    notifyListeners();
  }

  Future<List<Car>> browse({
    String query = '',
    String category = 'All',
    String sort = 'Newest',
    String? brand,
    double? minPrice,
    double? maxPrice,
    int? minYear,
    int? maxYear,
    bool availableOnly = false,
  }) =>
      _repository.cars(
        query: query,
        category: category,
        sort: sort,
        brand: brand,
        minPrice: minPrice,
        maxPrice: maxPrice,
        minYear: minYear,
        maxYear: maxYear,
        availableOnly: availableOnly,
      );

  Future<void> toggleFavorite(Car car) async {
    final current = user;
    if (current == null) return;
    await _repository.toggleFavorite(current.id, car.id);
    favoriteIds = await _repository.favorites(current.id);
    notifyListeners();
  }

  Future<void> saveCar(Map<String, Object?> values, {int? id}) async {
    final current = user;
    if (current == null ||
        (current.role != 'admin' && current.role != 'seller')) {
      throw StateError('Only sellers and administrators can manage listings.');
    }
    await _repository.saveCar(
      values,
      id: id,
      ownerId: current.id,
      isAdmin: current.role == 'admin',
    );
    await refresh();
  }

  Future<void> deleteCar(int id) async {
    final current = user;
    if (current == null) throw StateError('Sign in to manage listings.');
    await _repository.deleteCar(id,
        ownerId: current.id, isAdmin: current.role == 'admin');
    await refresh();
  }

  Future<void> setCarStatus(int id, String status) async {
    final current = user;
    if (current == null) throw StateError('Sign in to manage listings.');
    await _repository.setCarStatus(id, status,
        ownerId: current.id, isAdmin: current.role == 'admin');
    await refresh();
  }

  Future<void> requestPurchase(int carId) async {
    final current = user;
    if (current == null) throw StateError('Sign in to request a purchase.');
    await _repository.requestPurchase(current.id, carId);
    await refresh();
  }

  Future<void> updateRequestStatus(int requestId, String status) async {
    final current = user;
    if (current == null) throw StateError('Sign in to manage requests.');
    await _repository.updateRequestStatus(
      requestId,
      current.id,
      status,
      admin: current.role == 'admin',
    );
    await refresh();
  }

  Future<void> updateProfile(String name, String phone) async {
    final current = user;
    if (current == null) throw StateError('Sign in to edit your profile.');
    user = await _repository.updateProfile(
      id: current.id,
      name: name,
      phone: phone,
    );
    await refresh();
  }

  Future<void> setUserRole(int userId, String role) async {
    if (user?.role != 'admin') {
      throw StateError('Only administrators can change account roles.');
    }
    await _repository.setUserRole(userId, role);
    await refresh();
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final current = user;
    if (current == null) throw StateError('Sign in to change your password.');
    await _repository.changePassword(
      id: current.id,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
