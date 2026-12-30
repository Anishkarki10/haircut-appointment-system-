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

  String _query = '';
  String get query => _query;

  void search(String text) {
    _query = text.trim();
    notifyListeners();
  }

  // By what they wrote, or the customer's name, phone or email.
  bool _matches(AdminProblemReport report) {
    final q = _query.toLowerCase();
    if (q.isEmpty) return true;
    final customer = customerOf(report);
    return [report.description, customer?.name ?? '', customer?.email ?? '']
            .any((text) => text.toLowerCase().contains(q)) ||
        (customer?.phone ?? '').replaceAll(' ', '').contains(q.replaceAll(' ', ''));
  }

  // Open reports, or sorted ones, that fit the type and the search.
  List<AdminProblemReport> get visible => [
        for (final r in _reports)
          if (r.open != _showSorted && (_category == null || r.category == _category) && _matches(r)) r,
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

  // Reports being saved right now, so their button can wait.
  final Set<String> _busyIds = {};
  bool isBusy(String id) => _busyIds.contains(id);

  Future<bool> setSorted(AdminProblemReport report, bool sorted) async {
    if (!_busyIds.add(report.id)) return false;
    _error = null;
    notifyListeners();
    try {
      await _adminRepo.setReportSorted(report, sorted);
      final changed = report.withResolvedAt(sorted ? DateTime.now() : null);
      _reports = [for (final r in _reports) r.id == report.id ? changed : r];
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busyIds.remove(report.id);
      notifyListeners();
    }
  }

  void clear() {
    _busyIds.clear();
    _reports = [];
    _customers = {};
    _showSorted = false;
    _category = null;
    _query = '';
    _loaded = false;
    _error = null;
  }
}
