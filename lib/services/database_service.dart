import 'package:firebase_database/firebase_database.dart';
import '../models/medication_model.dart';
import '../models/schedule_model.dart';
import 'package:medidrop/services/notification_service.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  late final FirebaseDatabase _database;
  late final DatabaseReference _medicationsRef;

  DatabaseService._internal() {
    _database = FirebaseDatabase.instance;
    _medicationsRef = _database.ref('medications');
  }

  factory DatabaseService() {
    return _instance;
  }

  // Schedules reference
  DatabaseReference get _schedulesRef => _database.ref('schedules');

  // Add or update medication
  Future<void> saveMedication(Medication medication) async {
    try {
      await _medicationsRef.child(medication.id).set(medication.toJson());
    } catch (e) {
      rethrow;
    }
  }

  // Get single medication
  Future<Medication?> getMedication(String id) async {
    try {
      final event = await _medicationsRef.child(id).once();
      if (event.snapshot.exists) {
        return Medication.fromJson(
          Map<String, dynamic>.from(event.snapshot.value as Map),
        );
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  // Get all medications (real-time stream)
  Stream<List<Medication>> getMedicationsStream() {
    return _medicationsRef.onValue.map((event) {
      final medications = <Medication>[];
      if (event.snapshot.exists) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        data.forEach((key, value) {
          try {
            medications.add(
              Medication.fromJson(Map<String, dynamic>.from(value as Map)),
            );
          } catch (e) {
            // Silently skip invalid medications
          }
        });
      }
      return medications;
    });
  }

  // Delete medication
  Future<void> deleteMedication(String id) async {
    try {
      await _medicationsRef.child(id).remove();
    } catch (e) {
      rethrow;
    }
  }

  // Check connection
  Stream<bool> getConnectionStream() {
    return _database.ref('.info/connected').onValue.map((event) {
      return event.snapshot.value == true;
    });
  }

  // Get medication statistics
  Future<MedicationStats> getMedicationStats() async {
    try {
      final event = await _medicationsRef.once();
      if (!event.snapshot.exists) {
        return MedicationStats(totalMedications: 0);
      }

      final data = Map<String, dynamic>.from(event.snapshot.value as Map);
      final total = data.length;

      return MedicationStats(totalMedications: total);
    } catch (e) {
      rethrow;
    }
  }

  // Schedule a medication for a specific date/time
  Future<void> schedulemedication(
    String medicationId,
    DateTime scheduledTime, {
    String notes = '',
  }) async {
    try {
      final scheduleId = DateTime.now().millisecondsSinceEpoch.toString();
      final schedule = MedicineSchedule(
        id: scheduleId,
        medicationId: medicationId,
        scheduledTime: scheduledTime,
        isCompleted: false,
        isLateGiven: false,
        isMissed: false,
        notes: notes,
      );
      await _schedulesRef.child(scheduleId).set(schedule.toJson());
      // Schedule local notification for this schedule
      try {
        // Attempt to get medication name for notification body
        final med = await getMedication(medicationId);
        final medName = med?.name ?? 'Medication';
        await NotificationService().scheduleMedicationReminder(
          scheduleId,
          medName,
          scheduledTime,
        );
      } catch (_) {
        // ignore notification scheduling errors
      }
    } catch (e) {
      rethrow;
    }
  }

  // Get schedules for a medication (real-time stream)
  Stream<List<MedicineSchedule>> getSchedulesForMedication(
    String medicationId,
  ) {
    return _schedulesRef
        .orderByChild('medicationId')
        .equalTo(medicationId)
        .onValue
        .map((event) {
          final schedules = <MedicineSchedule>[];
          if (event.snapshot.exists) {
            final data = Map<String, dynamic>.from(event.snapshot.value as Map);
            data.forEach((key, value) {
              try {
                schedules.add(
                  MedicineSchedule.fromJson(
                    Map<String, dynamic>.from(value as Map),
                  ),
                );
              } catch (_) {}
            });
          }
          // Sort by scheduled time
          schedules.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
          return schedules;
        });
  }

  // Get all schedules (real-time stream)
  Stream<List<MedicineSchedule>> getAllSchedules() {
    return _schedulesRef.onValue.map((event) {
      final schedules = <MedicineSchedule>[];
      if (event.snapshot.exists) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        data.forEach((key, value) {
          try {
            schedules.add(
              MedicineSchedule.fromJson(
                Map<String, dynamic>.from(value as Map),
              ),
            );
          } catch (_) {}
        });
      }
      // Sort by scheduled time (newest first)
      schedules.sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));
      return schedules;
    });
  }

  // Mark schedule as completed
  Future<void> markScheduleCompleted(String scheduleId) async {
    try {
      // Determine if late by fetching schedule first
      bool late = false;
      try {
        final snap = await _schedulesRef.child(scheduleId).once();
        if (snap.snapshot.exists) {
          final data = Map<String, dynamic>.from(snap.snapshot.value as Map);
          final s = MedicineSchedule.fromJson(data);
          late = DateTime.now().isAfter(
            s.scheduledTime.add(const Duration(minutes: 10)),
          );
        }
      } catch (_) {}
      await _schedulesRef.child(scheduleId).update({
        'isCompleted': true,
        'isLateGiven': late,
        'givenTime': DateTime.now().millisecondsSinceEpoch,
      });
      // cancel the scheduled notification if any
      try {
        await NotificationService().cancelNotificationForSchedule(scheduleId);
      } catch (_) {}

      // Log a delivery event at the exact completion time for history/details
      try {
        final event = await _schedulesRef.child(scheduleId).once();
        if (event.snapshot.exists) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          final s = MedicineSchedule.fromJson(data);
          final med = await getMedication(s.medicationId);
          if (med != null) {
            // This shows a local notification and records a 'delivered' entry with timestamp now
            await NotificationService().showMedicationDelivered(med);
          }
        }
      } catch (_) {
        // ignore logging errors
      }
    } catch (e) {
      rethrow;
    }
  }

  // Mark schedule as missed (explicit user action)
  Future<void> markScheduleMissed(String scheduleId) async {
    try {
      await _schedulesRef.child(scheduleId).update({
        'isMissed': true,
        'isCompleted': false,
      });
      // cancel any scheduled notification
      try {
        await NotificationService().cancelNotificationForSchedule(scheduleId);
      } catch (_) {}
      // Log missed event to history
      try {
        final event = await _schedulesRef.child(scheduleId).once();
        if (event.snapshot.exists) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          final s = MedicineSchedule.fromJson(data);
          final med = await getMedication(s.medicationId);
          if (med != null) {
            await NotificationService().showMedicationMissed(med);
          }
        }
      } catch (_) {}
    } catch (e) {
      rethrow;
    }
  }

  // Delete schedule
  Future<void> deleteSchedule(String scheduleId) async {
    try {
      await _schedulesRef.child(scheduleId).remove();
      // cancel scheduled notification
      try {
        await NotificationService().cancelNotificationForSchedule(scheduleId);
      } catch (_) {}
    } catch (e) {
      rethrow;
    }
  }
}
