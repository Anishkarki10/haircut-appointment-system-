import 'package:flutter/material.dart';
import '../model/user_model.dart';
import '../repo/user_repo.dart';

class UserViewModel extends ChangeNotifier {
  final UserRepo _userRepo;
  UserViewModel({required UserRepo userRepo}) : _userRepo = userRepo;

  String? _error;
  String? get error => _error;
  bool _loading = false;
  bool get loading => _loading;
  String? _userId;
  String? get userId => _userId;
  UserModel? _users;
  UserModel? get users => _users;
  List<UserModel> _allUsers = [];
  List<UserModel> get allUsers => _allUsers;
  bool _verificationSent = false;
  bool get verificationSent => _verificationSent;
  bool get hasPassword => _userRepo.hasPassword;
  bool get hasGoogle => _userRepo.hasGoogle;
  String get currentEmail => _userRepo.currentEmail;
  bool get needsGoogleProfile => _userId != null && _users == null && hasGoogle;

  void setError(String? msg) { _error = msg; notifyListeners(); }
  void setLoading(bool value) { _loading = value; notifyListeners(); }
  void setUserId(String? id) { _userId = id; }
  void clearUser() { _userId = null; _users = null; _allUsers = []; }

  // role: 'customer' or 'barber'. The account's saved role must match.
  Future<bool> login(String email, String password, {String role = 'customer'}) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      final uid = await _userRepo.login(email, password);
      final user = await _userRepo.getUserByID(uid);
      if (user.role != role) throw Exception('wrong-role-${user.role}');
      _users = user;
      setUserId(uid);
      return true;
    } catch (e) {
      try { await _userRepo.signOut(); } catch (_) {}
      clearUser(); setError(e.toString()); return false;
    } finally { setLoading(false); }
  }

  Future<bool> register(String email, String password, UserModel model) async {
    if (loading) return false;
    setLoading(true); setError(null); _verificationSent = false;
    String? uid;
    try {
      uid = await _userRepo.register(email, password);
      await _userRepo.addUser(uid, model);
      setUserId(uid); _users = model;
      // If email delivery fails, keep the created account. Login can resend it.
      try {
        await _userRepo.sendVerification();
        _verificationSent = true;
      } catch (_) { _verificationSent = false; }
      return true;
    } catch (e) {
      String message = e.toString();
      if (uid != null) {
        try { await _userRepo.deleteAccount(uid, password); }
        catch (_) { message = 'Registration was incomplete'; }
      }
      try { await _userRepo.signOut(); } catch (_) {}
      clearUser(); setError(message); return false;
    } finally { setLoading(false); }
  }

  Future<bool> googleLogin() async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      final uid = await _userRepo.googleLogin();
      final user = await _userRepo.findUserByID(uid);
      // Google Sign-In is for customers only.
      if (user != null && user.isBarber) throw Exception('wrong-role-barber');
      _users = user;
      setUserId(uid);
      return true;
    } catch (e) {
      try { await _userRepo.signOut(); } catch (_) {}
      clearUser(); setError(e.toString()); return false;
    } finally { setLoading(false); }
  }

  Future<bool> completeGoogleProfile(UserModel model) async {
    if (loading || !needsGoogleProfile) return false;
    setLoading(true); setError(null);
    try {
      final uid = _userId!;
      // Never replace an existing returning customer's profile.
      final existing = await _userRepo.findUserByID(uid);
      if (existing == null) await _userRepo.addUser(uid, model);
      _users = existing ?? model;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  Future<bool> resendVerification(String email, String password) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.resendVerification(email, password);
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { clearUser(); setLoading(false); }
  }

  Future<bool> forgetPassword(String email) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.forgetPassword(email);

      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> signOut() async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.signOut();
      clearUser();
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> addUser(String id, UserModel model) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.addUser(id, model);
      setUserId(id); _users = model;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> editProfile(String id, UserModel model) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.editProfile(id, model);
      _users = model;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> deleteUser(String id) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.deleteUser(id);
      if (_userId == id) _users = null;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> changePassword(String id, String currentPassword, String newPassword) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.changePassword(id, currentPassword, newPassword);

      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> requestEmailChange(String id, String newEmail, String currentPassword) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.requestEmailChange(id, newEmail, currentPassword);

      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }


  Future<bool> deleteAccount(String id, String password) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      await _userRepo.deleteAccount(id, password);
      clearUser();
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  Future<void> getUserByID(String id) async {
    if (loading) return;
    setLoading(true); setError(null);
    try { _users = await _userRepo.getUserByID(id); setUserId(id); }
    catch (e) { _users = null; setError(e.toString()); }
    finally { setLoading(false); }
  }

  Future<void> getAllUser() async {
    if (loading) return;
    setLoading(true); setError(null);
    try { _allUsers = await _userRepo.getAllUser(); }
    catch (e) { _allUsers = []; setError(e.toString()); }
    finally { setLoading(false); }
  }
}
