import 'package:flutter/material.dart';

import '../model/user_model.dart';
import '../repo/shop_repo.dart';
import '../widgets/shop_model.dart';

class ShopViewModel extends ChangeNotifier {
  final ShopRepo _shopRepo;
  ShopViewModel({required ShopRepo shopRepo}) : _shopRepo = shopRepo;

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
  // True once the barber's listing was read, even if there was none.
  bool get myShopLoaded => _myShopLoaded;

  // Barbers: a save/remove is running. Kept apart from [loading] so a slow
  // background read never blocks the Save button.
  bool _saving = false;
  bool get saving => _saving;

  // Barbers: the profile saved but the public listing could not be updated.
  // Held here so the screens can show a warning and offer a retry, instead of
  // customers silently seeing old details.
  UserModel? _pendingSync;
  bool get needsSync => _pendingSync != null;
  String? _syncError;
  String? get syncError => _syncError;

  void setError(String? msg) { _error = msg; notifyListeners(); }
  void setLoading(bool value) { _loading = value; notifyListeners(); }

  Future<bool> loadShops() async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      _shops = await _shopRepo.getShops();
      _loaded = true;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  Future<bool> loadMyShop(String barberId) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      _myShop = await _shopRepo.getMyShop(barberId);
      _myShopLoaded = true;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  Future<bool> saveMyShop(UserModel barber, {
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    if (_saving) return false;
    _saving = true; setError(null);
    try {
      await _shopRepo.saveMyShop(barber, address: address, latitude: latitude, longitude: longitude);
      // A full save also writes the latest profile, so nothing is left to sync.
      _pendingSync = null; _syncError = null;
      _myShop = await _shopRepo.getMyShop(barber.id);
      _myShopLoaded = true;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { _saving = false; notifyListeners(); }
  }

  /// Keep the public listing in step with profile edits (name, title,
  /// specialties, services/startingPrice, acceptingClients). The saved address
  /// and coordinates are never touched. Returns false when the listing could
  /// not be updated; the change is then kept for [retrySync].
  Future<bool> syncProfile(UserModel barber) async {
    try {
      await _shopRepo.syncProfile(barber);
      _pendingSync = null; _syncError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _pendingSync = barber; _syncError = e.toString();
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
    _saving = true; setError(null);
    try {
      await _shopRepo.deleteMyShop(barberId);
      _myShop = null; _pendingSync = null; _syncError = null;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { _saving = false; notifyListeners(); }
  }

  void clear() {
    _myShop = null; _myShopLoaded = false; _shops = []; _loaded = false;
    _pendingSync = null; _syncError = null;
    notifyListeners();
  }
}
