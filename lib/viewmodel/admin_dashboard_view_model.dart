import 'package:flutter/material.dart';

import '../model/admin_stats.dart';
import '../repo/admin_repo.dart';

// Admin overview: platform figures for the dashboard.
class AdminDashboardViewModel extends ChangeNotifier {
  final AdminRepo _adminRepo;

  AdminDashboardViewModel({required AdminRepo adminRepo}) : _adminRepo = adminRepo;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  AdminStats _stats = AdminStats.empty;
  AdminStats get stats => _stats;

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  Future<bool> load() async {
    if (loading) return false;
    setLoading(true);
    setError(null);
    try {
      _stats = await _adminRepo.getStats();
      _loaded = true;
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  void clear() {
    _stats = AdminStats.empty;
    _loaded = false;
    _error = null;
  }
}
