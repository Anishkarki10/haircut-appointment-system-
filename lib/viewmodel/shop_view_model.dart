// Used by Customer and barber · Discover, Map and Shop Profile.
// Keeps the public shop list and the barber's own listing up to date.
import 'package:flutter/material.dart';

import '../model/user_model.dart';
import '../repo/shop_repo.dart';
import '../model/shop_model.dart';

class ShopViewModel extends ChangeNotifier {
  final ShopRepo _shopRepo;

  ShopViewModel({required ShopRepo shopRepo})
      : _shopRepo = shopRepo;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  // Customers: published shops.
  List<ShopModel> _shops = [];
  List<ShopModel> get shops => _shops;

  bool _loaded = false;
  bool get loaded => _loaded;

  // Barbers: their own listing.
  ShopModel? _myShop;
  ShopModel? get myShop => _myShop;

  bool _myShopLoaded = false;
  bool get myShopLoaded => _myShopLoaded;

  // Barbers: a save, update or remove operation is running.
  bool _saving = false;
  bool get saving => _saving;

  // Profile saved but the public listing could not be updated.
  UserModel? _pendingSync;
  bool get needsSync => _pendingSync != null;

  String? _syncError;
  String? get syncError => _syncError;

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  Future<bool> loadShops() async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      _shops = await _shopRepo.getShops();
      _loaded = true;

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> loadMyShop(String barberId) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      _myShop = await _shopRepo.getMyShop(barberId);
      _myShopLoaded = true;

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> saveMyShop(
      UserModel barber, {
        required String address,
        required double latitude,
        required double longitude,
      }) async {
    if (_saving) return false;

    _saving = true;
    setError(null);

    try {
      await _shopRepo.saveMyShop(
        barber,
        address: address,
        latitude: latitude,
        longitude: longitude,
      );

      // Full save writes the latest profile.
      _pendingSync = null;
      _syncError = null;

      _myShop = await _shopRepo.getMyShop(barber.id);
      _myShopLoaded = true;

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  // US75: Update the barber's shop name.
  Future<bool> updateShopName(
      String barberId,
      String newName,
      ) async {
    if (_saving) return false;

    if (newName.trim().isEmpty) {
      setError('Shop name cannot be empty');
      return false;
    }

    _saving = true;
    setError(null);

    try {
      await _shopRepo.updateShopName(
        barberId,
        newName.trim(),
      );

      // Invalidate the previously loaded customer shop list.
      _loaded = false;

      // Refresh the barber's shop after a successful update.
      try {
        _myShop = await _shopRepo.getMyShop(barberId);
        _myShopLoaded = true;
      } catch (e) {
        _myShopLoaded = false;
        setError('Shop name saved, but could not refresh shop details');
      }

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  // US96: Show or hide the salon's public phone number ('' hides it).
  Future<bool> updateShopPhone(String barberId, String phone) async {
    if (_saving) return false;

    _saving = true;
    setError(null);

    try {
      await _shopRepo.updateShopPhone(barberId, phone);
      _myShop?.phone = phone;
      // Customers get the new number the next time the list loads.
      _loaded = false;
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  /// Keep the public listing in step with profile edits.
  /// The saved address and coordinates are never touched.
  Future<bool> syncProfile(UserModel barber) async {
    try {
      await _shopRepo.syncProfile(barber);

      _pendingSync = null;
      _syncError = null;

      notifyListeners();
      return true;
    } catch (e) {
      _pendingSync = barber;
      _syncError = e.toString();

      notifyListeners();
      return false;
    }
  }

  /// Try the last failed listing update again.
  Future<bool> retrySync() async {
    final barber = _pendingSync;

    if (barber == null) return true;

    return syncProfile(barber);
  }

  /// Take the barber's shop off the customer map.
  Future<bool> deleteMyShop(String barberId) async {
    if (_saving) return false;

    _saving = true;
    setError(null);

    try {
      await _shopRepo.deleteMyShop(barberId);

      _myShop = null;
      _pendingSync = null;
      _syncError = null;

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  void clear() {
    _myShop = null;
    _myShopLoaded = false;
    _shops = [];
    _loaded = false;
    _pendingSync = null;
    _syncError = null;

    notifyListeners();
  }
}