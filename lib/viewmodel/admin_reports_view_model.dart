// Used by Admin · Problem reports and Overview.
// US106: the problems customers reported, so the admin can sort them out.
import 'package:flutter/material.dart';

import '../model/admin_problem_report.dart';
import '../model/customer_problem_report.dart';
import '../repo/admin_repo.dart';

class AdminReportsViewModel extends ChangeNotifier {
  final AdminRepo _adminRepo;

  AdminReportsViewModel({required AdminRepo adminRepo}) : _adminRepo = adminRepo;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  List<AdminProblemReport> _reports = []; // newest first
  Map<String, AdminReportCustomer> _customers = {};

  List<AdminProblemReport> get reports => _reports;
  int get openCount => _reports.where((r) => r.open).length;

  // Null when the customer has deleted their account.
  AdminReportCustomer? customerOf(AdminProblemReport report) => _customers[report.customerId];

  AdminProblemReport? reportById(String id) => _reports.where((r) => r.id == id).firstOrNull;

  bool _showSorted = false;
  bool get showSorted => _showSorted;

  void setShowSorted(bool value) {
    _showSorted = value;
    notifyListeners();
  }

  ProblemCategory? _category; // null shows every type
  ProblemCategory? get category => _category;

  void setCategory(ProblemCategory? category) {
    _category = category;
    notifyListeners();
  }

  // Open reports, or sorted ones, of the chosen type.
  List<AdminProblemReport> get visible => [
        for (final r in _reports)
          if (r.open != _showSorted && (_category == null || r.category == _category)) r,
      ];

  Future<bool> load() async {
    if (_loading) return false;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final reports = await _adminRepo.problemReports();
      _customers = await _adminRepo.reportCustomers({for (final r in reports) r.customerId});
      _reports = reports;
      _loaded = true;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void clear() {
    _reports = [];
    _customers = {};
    _showSorted = false;
    _category = null;
    _loaded = false;
    _error = null;
  }
}
