import '../model/user_model.dart';
import '../repo/user_repo.dart';

import 'package:flutter/material.dart';

class UserViewModel extends ChangeNotifier {

  final UserRepo _userRepo;

  UserViewModel({
    required UserRepo userRepo,
  }) : _userRepo = userRepo;

  // ---------------- Error ----------------

  String? _error;

  String? get error => _error;

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  // ---------------- Loading ----------------

  bool _loading = false;

  bool get loading => _loading;

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  // ---------------- User ID ----------------

  String? _userId;

  String? get userId => _userId;

  void setUserId(String? id) {
    _userId = id;
    notifyListeners();
  }

  // ---------------- Current User ----------------

  UserModel? _users;

  UserModel? get users => _users;

  // ---------------- All Users ----------------

  List<UserModel>? _allUsers = [];

  List<UserModel>? get allUsers => _allUsers;

  // ---------------- Login ----------------

  Future<bool> login(
      String email,
      String password,
      ) async {
    setLoading(true);
    setError(null);

    _users = null;
    _userId = null;

    String? uid;

    try {
      uid = await _userRepo.login(
        email,
        password,
      );

      final data = await _userRepo.getUserByID(uid);

      _users = data;

      setUserId(uid);

      return true;

    } catch (e) {

      if (uid != null) {
        try {
          await _userRepo.signOut();
        } catch (_) {}
      }

      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Register ----------------

  Future<bool> register(
      String email,
      String password,
      UserModel model,
      ) async {
    setLoading(true);
    setError(null);

    String? uid;

    _users = null;
    _userId = null;

    try {
      uid = await _userRepo.register(
        email,
        password,
      );

      model.id = uid;
      model.email = email;

      await _userRepo.addUser(uid, model);

      _users = model;

      setUserId(uid);

      return true;

    } catch (e) {

      String message = e.toString();

      // Attempt to remove an incomplete registration.
      if (uid != null) {
        try {
          await _userRepo.deleteAccount(
            uid,
            password,
          );
        } catch (_) {
          message =
          "Registration was incomplete. "
              "Please contact support before retrying.";

          try {
            await _userRepo.signOut();
          } catch (_) {}
        }
      }

      setError(message);

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Forgot Password ----------------

  Future<bool> forgetPassword(String email) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.forgetPassword(email);

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Sign Out ----------------

  Future<bool> signOut() async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.signOut();

      _users = null;
      _allUsers = [];

      setUserId(null);

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Change Password ----------------

  Future<bool> changePassword(
      String id,
      String currentPassword,
      String newPassword,
      ) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.changePassword(
        id,
        currentPassword,
        newPassword,
      );

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Change Email ----------------

  Future<bool> requestEmailChange(
      String id,
      String newEmail,
      String currentPassword,
      ) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.requestEmailChange(
        id,
        newEmail,
        currentPassword,
      );

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Delete Account ----------------

  Future<bool> deleteAccount(
      String id,
      String password,
      ) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.deleteAccount(
        id,
        password,
      );

      _users = null;
      _allUsers = [];

      setUserId(null);

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Add User ----------------

  Future<bool> addUser(
      String id,
      UserModel model,
      ) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.addUser(
        id,
        model,
      );

      if (_userId == id) {
        _users = model;
        notifyListeners();
      }

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Edit Profile ----------------

  Future<bool> editProfile(
      String id,
      UserModel model,
      ) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.editProfile(
        id,
        model,
      );

      // Update the UI only after the database saves.
      if (_userId == id) {
        _users = model;
        notifyListeners();
      }

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Delete User Document ----------------

  Future<bool> deleteUser(String id) async {
    setLoading(true);
    setError(null);

    try {
      await _userRepo.deleteUser(id);

      if (_userId == id) {
        _users = null;
        notifyListeners();
      }

      return true;

    } catch (e) {
      setError(e.toString());

      return false;

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Get User By ID ----------------

  Future<void> getUserByID(String id) async {
    setLoading(true);
    setError(null);

    try {
      final data = await _userRepo.getUserByID(id);

      _users = data;

      notifyListeners();

    } catch (e) {
      _users = null;

      setError(e.toString());

      notifyListeners();

    } finally {
      setLoading(false);
    }
  }

  // ---------------- Get All Users ----------------

  Future<void> getAllUser() async {
    setLoading(true);
    setError(null);

    try {
      final data = await _userRepo.getAllUser();

      _allUsers = data;

      notifyListeners();

    } catch (e) {
      _allUsers = [];

      setError(e.toString());

      notifyListeners();

    } finally {
      setLoading(false);
    }
  }

}