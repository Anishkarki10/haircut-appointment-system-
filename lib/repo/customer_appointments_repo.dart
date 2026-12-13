import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../model/customer_appointment.dart';

class CustomerAppointmentsResult {
  const CustomerAppointmentsResult(this.appointments, {required this.isCached});
  final List<CustomerAppointment> appointments;
  final bool isCached;
}

// Only the signed-in customer's records are queried. Never read all bookings.
class CustomerAppointmentsRepo {
  CustomerAppointmentsRepo({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Stream<CustomerAppointmentsResult> watchMyAppointments(String uid) {
    if (_auth.currentUser?.uid != uid) {
      return Stream.error(StateError('Sign in to view appointments.'));
    }
    return _firestore.collection('bookings').where('customerId', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true).map((snapshot) {
      if (_auth.currentUser?.uid != uid) throw StateError('Account changed.');
      final appointments = <CustomerAppointment>[];
      for (final doc in snapshot.docs) {
        if (doc.data()['customerId'] != uid) throw StateError('Unexpected appointment owner.');
        appointments.add(CustomerAppointment.fromMap(doc.id, doc.data()));
      }
      return CustomerAppointmentsResult(appointments, isCached: snapshot.metadata.isFromCache);
    });
  }
}
