// Used by Customer · Profile.
// Checks the account before the customer changes workspace.
// Checks the account and role before switching workspace.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../model/user_model.dart';

// Verify the requested workspace without replacing the active Firebase session.
// The normal login flow still makes the final access decision.
class WorkspaceCheck {
  // Checks the requested workspace credentials and role.
  static Future<void> verify(String email, String password, String role) async {
    // Use a separate Firebase app to check the new account without replacing the current session.
    final app = await Firebase.initializeApp(
      name: 'workspace-check-${DateTime.now().microsecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    FirebaseAuth? temporary;
    FirebaseFirestore? store;
    try {
      final auth = FirebaseAuth.instanceFor(app: app);
      temporary = auth;
      final result = await auth.signInWithEmailAndPassword(
        email: email.trim(), password: password,
      );
      final user = result.user;
      if (user == null || !user.emailVerified) throw Exception('email-not-verified');
      final token = await user.getIdTokenResult(true);
      if (role == 'admin' && token.claims?['admin'] == true) return;
      final db = FirebaseFirestore.instanceFor(app: app);
      store = db;
      db.settings = const Settings(persistenceEnabled: false);
      const server = GetOptions(source: Source.server);
      // For admin access, check the admin record if the token has no admin claim.
      if (role == 'admin') {
        final admin = await db.collection('admins').doc(user.uid).get(server);
        if (!admin.exists) throw Exception('not-admin');
        return;
      }
      final doc = await db.collection('users').doc(user.uid).get(server);
      final data = doc.data();
      if (data == null) throw Exception('missing-profile');
      final profile = UserModel.fromMap(data);
      // Reject an account trying to open the wrong workspace.
      if (profile.role != role) throw Exception('wrong-role-${profile.role}');
      if (profile.isBarber && !profile.isApproved) {
        throw Exception('barber-${profile.approvalStatus}');
      }
    } finally {
      try {
        await temporary?.signOut();
      } finally {
        try {
          await store?.terminate();
        } finally {
          await app.delete();
        }
      }
    }
  }
}