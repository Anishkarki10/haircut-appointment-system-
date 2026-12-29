// Used by Barber · Hours and Staff.
// Reads and updates the salon schedule in Firestore.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/barber_schedule_model.dart';
import 'schedule_repo.dart';

class ScheduleRepoImpl implements ScheduleRepo {
  final db = FirebaseFirestore.instance;

  // One document per barber, keyed by the barber's user id (like `shops`).
  late final CollectionReference<Map<String, dynamic>> collection = db.collection('schedules');

  @override
  Future<BarberScheduleModel?> getSchedule(String barberId) async {
    final doc = await collection.doc(barberId).get();
    final data = doc.data();
    return data == null ? null : BarberScheduleModel.fromMap(doc.id, data);
  }

  @override
  Future<void> saveSchedule(BarberScheduleModel schedule) async {
    // Check here too so a bad value never reaches Firestore.
    for (final hours in schedule.weeklyHours.values) {
      if (hours != null && !hours.isValid) throw Exception('invalid-hours');
    }
    // set() replaces the document, so removed breaks or days off are gone.
    await collection.doc(schedule.barberId).set(schedule.toMap());
  }
}
