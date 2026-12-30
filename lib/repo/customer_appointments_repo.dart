// Used by Customer · Bookings and Appointment Details.
// Loads the signed-in customer's appointments and handles booking changes.
// Reads and updates appointments owned by the current customer.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../model/appointment.dart';
import '../model/booking_slot.dart';

class CustomerAppointmentsResult {
  const CustomerAppointmentsResult(this.appointments, {
    required this.isCached, this.unreadable = 0,
  });
  final int unreadable;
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

  // Streams only the appointments belonging to the signed-in customer.
  Stream<CustomerAppointmentsResult> watchMyAppointments(String uid) {
    if (_auth.currentUser?.uid != uid) {
      return Stream.error(StateError('Sign in to view appointments.'));
    }
    return _firestore.collection('bookings').where('customerId', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true).map((snapshot) {
      if (_auth.currentUser?.uid != uid) throw StateError('Account changed.');
      final appointments = <CustomerAppointment>[];
      int unreadable = 0;
      for (final doc in snapshot.docs) {
        if (doc.data()['customerId'] != uid) throw StateError('Unexpected appointment owner.');
        // Owner checks stay outside parsing so an account mismatch still fails.
        try {
          appointments.add(CustomerAppointment.fromMap(doc.id, doc.data()));
        } on FormatException {
          unreadable++;
        } on TypeError {
          unreadable++;
        } on ArgumentError {
          unreadable++;
        }
      }
      return CustomerAppointmentsResult(appointments, unreadable: unreadable,
          isCached: snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites);
    });
  }

  // Read the latest booking and availability inside the same transaction.
  // Releasing slots and retaining the cancelled booking are one atomic write.
  Future<void> cancelAppointment(String bookingId, {CustomerAppointment? original}) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('Sign in with a verified account first.');
    }
    final booking = _firestore.collection('bookings').doc(bookingId);
    try {
      // Apply the related Firestore writes together in one transaction.
      await _firestore.runTransaction((transaction) async {
        final data = (await transaction.get(booking)).data();
        if (data == null || data['customerId'] != user.uid) {
          throw StateError('Appointment not found.');
        }
        // A retry after a successful cancellation must not release slots again.
        if (data['status'] == 'cancelled') return;
        final appointment = CustomerAppointment.fromMap(bookingId, data);
        if (original != null && !appointment.sameBooking(original)) {
          throw StateError('Appointment changed. Check the latest details before cancelling.');
        }
        if (!appointment.canCancel(DateTime.now())) {
          throw StateError('Only upcoming appointments can be cancelled.');
        }
        final date = data['date'];
        final blocks = data['blocks'];
        if (date is! String || blocks is! List || blocks.isEmpty ||
            blocks.any((b) => b is! int || b < 0 || b >= 48) ||
            blocks.toSet().length != blocks.length) {
          throw StateError('Invalid reservation details.');
        }
        // Salon capacity: free the chair this booking used. Bookings made
        // before chairs existed have no 'chair' field and used chair 0.
        final chair = data['chair'] is int ? data['chair'] as int : 0;
        final day = _firestore.collection('bookingDays')
            .doc(appointment.barberId).collection('dates').doc(chairDayId(date, chair));
        final occupied = (await transaction.get(day)).data()?['occupied'];
        if (occupied is! List || occupied.any((b) => b is! int || b < 0 || b >= 48) ||
            occupied.toSet().length != occupied.length ||
            !blocks.every(occupied.contains)) {
          throw StateError('Reservation data is inconsistent. Contact support.');
        }
        final remaining = occupied.cast<int>().where((b) => !blocks.contains(b)).toList()..sort();
        if (_auth.currentUser?.uid != user.uid) throw StateError('Account changed.');
        transaction.update(day, {'occupied': remaining, 'lastBookingId': bookingId});
        transaction.update(booking, {
          'status': 'cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (_) {
      // If the connection dropped after the write, confirm the server state.
      // Never infer cancellation from a cached record.
      try {
        final saved = (await booking.get(const GetOptions(source: Source.server))).data();
        if (_auth.currentUser?.uid == user.uid && saved?['customerId'] == user.uid &&
            saved?['status'] == 'cancelled') {
          return;
        }
      } catch (_) {
        // The caller can safely retry using the same booking reference.
      }
      rethrow;
    }
  }
  // Updates only the notes on an appointment that still belongs to the customer.
  Future<void> updateNotes(String bookingId, String notes,
      {CustomerAppointment? original}) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified || notes.trim().length > 500) {
      throw StateError('Invalid notes or account.');
    }
    final ref = _firestore.collection('bookings').doc(bookingId);
    await _firestore.runTransaction<void>((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data == null || data['customerId'] != user.uid ||
          _auth.currentUser?.uid != user.uid) {
        throw StateError('Appointment unavailable.');
      }
      final current = CustomerAppointment.fromMap(bookingId, data);
      if (!current.canCancel(DateTime.now())) {
        throw StateError('This appointment can no longer be edited.');
      }
      if (original != null && !current.sameBooking(original)) {
        throw StateError('Appointment changed. Check the latest details.');
      }
      if (current.notes == notes.trim()) return;
      transaction.update(ref, {'notes': notes.trim()});
    });
  }
}