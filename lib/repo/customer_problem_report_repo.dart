// Used by Customer · Report Problem.
// Saves a support request for the signed-in customer.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/customer_problem_report.dart';

// US106: Handles customer problem report submissions.
class CustomerProblemReportRepo {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CustomerProblemReportRepo({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  // Keep each customer's reports under their own account.
  CollectionReference<Map<String, dynamic>> reports(
      String customerId,
      ) {
    return _firestore
        .collection('users')
        .doc(customerId)
        .collection('problemReports');
  }

  // Reuse this ID when retrying the same report.
  String createReportId(String customerId) {
    return reports(customerId).doc().id;
  }

  Future<void> submitReport({
    required String customerId,
    required String reportId,
    required CustomerProblemReport report,
  }) async {
    final user = _auth.currentUser;

    // Only the verified account owner can submit a report.
    if (user == null ||
        !user.emailVerified ||
        user.uid != customerId) {
      throw StateError('Please sign in again.');
    }

    final error = report.validationError;

    if (error != null) {
      throw ArgumentError(error);
    }

    if (reportId.isEmpty || reportId.contains('/')) {
      throw ArgumentError('Invalid report ID.');
    }

    final reference = reports(customerId).doc(reportId);
    final data = report.toMap();

    // Use a transaction to avoid duplicates when retrying.
    await _firestore.runTransaction<void>((transaction) async {
      final existing = await transaction.get(reference);

      if (_auth.currentUser?.uid != customerId) {
        throw StateError('Account changed.');
      }

      if (existing.exists) {
        final saved = existing.data();

        if (saved?['category'] == data['category'] &&
            saved?['description'] == data['description']) {
          return;
        }

        throw StateError('Report already exists.');
      }

      // Save the report with the server timestamp.
      transaction.set(reference, {
        ...data,
        'customerId': customerId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}