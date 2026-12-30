// Used by Barber · Hours and Staff.
// Defines the requests for opening hours and staff schedules.
import '../model/barber_schedule_model.dart';

/// Barber working schedules (weekly hours, breaks, days off), stored at
/// Firestore `schedules/{barberId}`. Barbers write their own; customers read
/// them to know when a shop can be booked.
abstract class ScheduleRepo {
  /// The barber's saved schedule, or null if they have never saved one.
  Future<BarberScheduleModel?> getSchedule(String barberId);

  /// Save the whole schedule, replacing what was stored.
  Future<void> saveSchedule(BarberScheduleModel schedule);
}
