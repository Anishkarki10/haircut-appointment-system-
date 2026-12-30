// Used by Admin · Review Registrations.
// Loads pending barbers and records approval or rejection.
import 'package:flutter/material.dart';

import '../model/user_model.dart';
import '../repo/user_repo.dart';

// Admin side: the list of barbers waiting for approval.
class RegistrationReviewViewModel extends ChangeNotifier {
  final UserRepo _userRepo;

  RegistrationReviewViewModel({required UserRepo userRepo}) : _userRepo = userRepo;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  List<UserModel> _pending = [];
  List<UserModel> get pending => _pending;

  // When the pending list was last read, for the "All caught up" message.
  DateTime? _checkedAt;
  DateTime? get checkedAt => _checkedAt;

  // Barbers being approved or rejected right now, so their buttons can spin.
  final Set<String> _busyIds = {};
  bool isBusy(String id) => _busyIds.contains(id);

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  // US #83: who has waited longest comes first. Salons without a date signed
  // up before it was saved, so they go ahead of the rest, by name.
  static int oldestFirst(UserModel a, UserModel b) {
    final first = a.appliedAt, second = b.appliedAt;
    if (first != null && second != null && first != second) return first.compareTo(second);
    if (first == null && second != null) return -1;
    if (first != null && second == null) return 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  Future<bool> loadPending() async {
    if (loading) return false;
    setLoading(true);
    setError(null);
    try {
      final barbers = await _userRepo.getPendingBarbers();
      barbers.sort(oldestFirst);
      _pending = barbers;
      _checkedAt = DateTime.now();
      _loaded = true;
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> approve(String id) => _decide(id, UserModel.approvedStatus);
  // US #43: the owner sees [reason] when they try to log in.
  Future<bool> reject(String id, String reason) =>
      _decide(id, UserModel.rejectedStatus, reason: reason);

  // Save the decision, then drop the barber from the pending list.
  Future<bool> _decide(String id, String status, {String reason = ''}) async {
    if (_busyIds.contains(id)) return false;
    _busyIds.add(id);
    setError(null);
    try {
      await _userRepo.setApprovalStatus(id, status, reason: reason);
      _pending = _pending.where((u) => u.id != id).toList();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busyIds.remove(id);
      notifyListeners();
    }
  }

  void clear() {
    _pending = [];
    _checkedAt = null;
    _loaded = false;
    _busyIds.clear();
    _error = null;
  }
}
