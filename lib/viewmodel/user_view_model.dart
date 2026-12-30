// Used by Customer, barber and admin · Login, Register and Profile.
// Keeps the signed-in account and reports the result of each account action.
// Manages user authentication, profile data and the loading and error states.
import 'package:flutter/material.dart';
import '../model/user_model.dart';
import '../repo/user_repo.dart';
import '../utils/shared/app_preferences.dart';

class UserViewModel extends ChangeNotifier {
  // The repository handles Firebase requests.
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

  String? _verificationError;
  String? get verificationError => _verificationError;

  // Used by the login and account settings screens.
  bool get hasPassword => _userRepo.hasPassword;
  bool get hasGoogle => _userRepo.hasGoogle;
  String get currentEmail => _userRepo.currentEmail;
  bool get needsGoogleProfile =>
      _userId != null && _users == null && hasGoogle;

  // Updates the error message seen by the screens.
  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  // Updates the busy state and notifies the UI.
  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  // Updates the current user ID.
  void setUserId(String? id) {
    _userId = id;
  }

  // US75: Update the cached shop name after a successful Firestore save.
  bool applySavedShopName(
      String barberId,
      String newName,
      ) {
    final user = _users;
    final shopName = newName.trim();

    if (user == null ||
        user.id != barberId ||
        !user.isBarber ||
        shopName.isEmpty) {
      return false;
    }

    _users = user.copyWith(shopName: shopName);
    notifyListeners();

    return true;
  }

  // Clear the local user details after signing out.
  void clearUser() {
    _userId = null;
    _users = null;
    _allUsers = [];
  }

  // Local storage is a convenience, not proof of authorization.
  Future<void> rememberLogin(String uid, String role) async {
    try {
      // Use the shared AppPreferences helper from app_preferences.dart.
      await AppPreferences.saveLogin(uid, role);
    } catch (_) {
      try {
        await AppPreferences.clearLogin();
      } catch (_) {}

      debugPrint('Unable to remember login on this device.');
    }
  }

  // Clears the saved session information.
  Future<void> forgetLogin() async {
    clearUser();

    try {
      await AppPreferences.clearLogin();
    } catch (_) {
      debugPrint('Unable to clear local login preferences.');
    }
  }

  // Restore only a matching verified Firebase session with a valid role.
  Future<String?> restoreLogin() async {
    if (loading) return null;

    setLoading(true);
    setError(null);

    try {
      final savedId = await AppPreferences.getUserId();
      final role = await AppPreferences.getRole();
      final uid = await _userRepo.restoreVerifiedSession();

      if (uid == null ||
          savedId != uid ||
          (role != 'customer' &&
              role != 'barber' &&
              role != 'admin')) {
        throw StateError('No matching saved login');
      }

      if (role == 'admin') {
        if (!await _userRepo.isAdmin(uid)) {
          throw Exception('not-admin');
        }

        _users = null;
      } else {
        final user = await _userRepo.getUserByID(uid);

        if (user.role != role) {
          throw Exception('wrong-role-${user.role}');
        }

        if (user.isBarber && !user.isApproved) {
          throw Exception('barber-${user.approvalStatus}');
        }

        _users = user;
      }

      setUserId(uid);
      return role;
    } catch (e) {
      try {
        await _userRepo.signOut();
      } catch (_) {}

      await forgetLogin();
      return null;
    } finally {
      setLoading(false);
    }
  }

  // Check the saved account role before opening the home screen.
  Future<bool> login(
      String email,
      String password, {
        String role = 'customer',
      }) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      final uid = await _userRepo.login(email, password);
      final user = await _userRepo.getUserByID(uid);

      if (user.role != role) {
        throw Exception('wrong-role-${user.role}');
      }

      if (user.isBarber && user.isPending) {
        throw Exception('barber-pending');
      }

      // Pass the admin's reason on so the login screen can show it.
      if (user.isBarber && user.isRejected) {
        throw Exception('barber-rejected${UserModel.rejectionMarker}${user.rejectionReason.trim()}');
      }

      _users = user;
      setUserId(uid);

      await rememberLogin(uid, role);
      return true;
    } catch (e) {
      try {
        await _userRepo.signOut();
      } catch (_) {}

      await forgetLogin();
      setError(e.toString());

      return false;
    } finally {
      setLoading(false);
    }
  }

  // Admin login.
  Future<bool> adminLogin(
      String email,
      String password,
      ) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      final uid = await _userRepo.login(email, password);

      if (!await _userRepo.isAdmin(uid)) {
        throw Exception('not-admin');
      }

      _users = null;
      setUserId(uid);

      await rememberLogin(uid, 'admin');
      return true;
    } catch (e) {
      try {
        await _userRepo.signOut();
      } catch (_) {}

      await forgetLogin();
      setError(e.toString());

      return false;
    } finally {
      setLoading(false);
    }
  }

  // Create an account and save its details.
  Future<bool> register(
      String email,
      String password,
      UserModel model,
      ) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    _verificationSent = false;
    _verificationError = null;

    String? uid;

    try {
      await forgetLogin();

      uid = await _userRepo.register(email, password);
      await _userRepo.addUser(uid, model);

      setUserId(uid);
      _users = model;

      try {
        await _userRepo.sendVerification();
        _verificationSent = true;
      } catch (e) {
        _verificationSent = false;
        _verificationError = e.toString();
      }

      return true;
    } catch (e) {
      String message = e.toString();

      if (uid != null) {
        try {
          await _userRepo.deleteAccount(uid, password);
        } catch (_) {
          message = 'Registration was incomplete';
        }
      }

      try {
        await _userRepo.signOut();
      } catch (_) {}

      await forgetLogin();
      setError(message);

      return false;
    } finally {
      setLoading(false);
    }
  }

  // Check if the Google user already has a profile.
  Future<bool> googleLogin() async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await forgetLogin();

      final uid = await _userRepo.googleLogin();
      final user = await _userRepo.findUserByID(uid);

      if (user != null && user.role != 'customer') {
        throw Exception('wrong-role-${user.role}');
      }

      _users = user;
      setUserId(uid);

      if (user != null) {
        await rememberLogin(uid, 'customer');
      }

      return true;
    } catch (e) {
      try {
        await _userRepo.signOut();
      } catch (_) {}

      await forgetLogin();
      setError(e.toString());

      return false;
    } finally {
      setLoading(false);
    }
  }

  // Save details for a new Google user.
  Future<bool> completeGoogleProfile(UserModel model) async {
    if (loading || !needsGoogleProfile) return false;

    setLoading(true);
    setError(null);

    try {
      final uid = _userId!;
      final existing = await _userRepo.findUserByID(uid);

      if (existing == null) {
        await _userRepo.addUser(uid, model);
      }

      _users = existing ?? model;

      await rememberLogin(uid, 'customer');
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Request another verification email.
  Future<bool> resendVerification(
      String email,
      String password,
      ) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await _userRepo.resendVerification(email, password);
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      await forgetLogin();
      setLoading(false);
    }
  }

  // Send the password reset link.
  Future<bool> forgetPassword(String email) async {
    if (loading) return false;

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

  // Sign out and clear the saved user state.
  Future<bool> signOut() async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await _userRepo.signOut();
      await forgetLogin();

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Save a customer profile.
  Future<bool> addUser(
      String id,
      UserModel model,
      ) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await _userRepo.addUser(id, model);

      setUserId(id);
      _users = model;

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Save the updated profile.
  Future<bool> editProfile(
      String id,
      UserModel model,
      ) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await _userRepo.editProfile(id, model);
      _users = model;

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Remove the user document.
  Future<bool> deleteUser(String id) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await _userRepo.deleteUser(id);

      if (_userId == id) {
        _users = null;
      }

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Update the password through the repository.
  Future<bool> changePassword(
      String id,
      String currentPassword,
      String newPassword,
      ) async {
    if (loading) return false;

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

  // Request verification for the new email.
  Future<bool> requestEmailChange(
      String id,
      String newEmail,
      String currentPassword,
      ) async {
    if (loading) return false;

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

  // Delete the account and clear local data.
  Future<bool> deleteAccount(
      String id,
      String password,
      ) async {
    if (loading) return false;

    setLoading(true);
    setError(null);

    try {
      await _userRepo.deleteAccount(id, password);
      await forgetLogin();

      try {
        await AppPreferences.clearFavourites(id);
      } catch (_) {}

      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  // Load a single user.
  Future<void> getUserByID(String id) async {
    if (loading) return;

    setLoading(true);
    setError(null);

    try {
      _users = await _userRepo.getUserByID(id);
      setUserId(id);
    } catch (e) {
      _users = null;
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }

  // Load the user list.
  Future<void> getAllUser() async {
    if (loading) return;

    setLoading(true);
    setError(null);

    try {
      _allUsers = await _userRepo.getAllUser();
    } catch (e) {
      _allUsers = [];
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }
}