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
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  Future<bool> saveMyShop(UserModel barber, {
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _shopRepo.saveMyShop(barber, address: address, latitude: latitude, longitude: longitude);
      _myShop = await _shopRepo.getMyShop(barber.id);
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  // Keep the public listing in step with profile edits. Failures are ignored
  // here because the profile itself already saved.
  Future<void> syncProfile(UserModel barber) async {
    try { await _shopRepo.syncProfile(barber); } catch (_) {}
  }

  void clear() { _myShop = null; _shops = []; _loaded = false; notifyListeners(); }
}
