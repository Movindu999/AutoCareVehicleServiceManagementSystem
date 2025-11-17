import 'package:flutter/material.dart';
import 'dart:async';
import 'screens/dashboard_screen2.dart';
import 'screens/schedule_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'models/schedule_model.dart';

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _currentIndex = 0;
  Timer? _medicineCheckTimer;
  final DatabaseService _databaseService = DatabaseService();
  // Track which schedules have shown on-time and missed alerts
  final Set<String> _shownOnTimeAlerts = {};
  final Set<String> _shownMissedAlerts = {};
  static const int _missedThresholdMinutes = 10; // grace period

  final List<Widget> _screens = [
    const DashboardScreen(),
    const ScheduleScreen(),
    const HistoryScreen(),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _startMedicineTimeChecker();
  }

  @override
  void dispose() {
    _medicineCheckTimer?.cancel();
    super.dispose();
  }

  void _startMedicineTimeChecker() {
    // Check every 30 seconds if it's time to give medicine
    _medicineCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _checkForMedicineTime();
    });
    // Also check immediately on start
    _checkForMedicineTime();
  }

  Future<void> _checkForMedicineTime() async {
    try {
      final schedules = await _databaseService.getAllSchedules().first;
      final now = DateTime.now();

      for (final schedule in schedules) {
        if (schedule.isCompleted || schedule.isMissed) {
          continue; // skip completed or explicitly missed
        }

        final scheduledTime = schedule.scheduledTime;
        final diffMinutes = scheduledTime.difference(now).inMinutes;

        // Show reminder exactly at time window (arrived within last minute)
        if (diffMinutes <= 0 && diffMinutes >= -1) {
          if (!_shownOnTimeAlerts.contains(schedule.id)) {
            _shownOnTimeAlerts.add(schedule.id);
            _showMedicineTimeAlert(schedule);
          }
          continue;
        }

        // If time has passed beyond grace period and not marked complete, show missed alert once
        if (diffMinutes < -_missedThresholdMinutes &&
            !_shownMissedAlerts.contains(schedule.id)) {
          _shownMissedAlerts.add(schedule.id);
          _showMissedMedicineAlert(schedule);
          continue;
        }
      }
    } catch (e) {
      // Ignore errors in background checking
    }
  }

  Future<void> _showMedicineTimeAlert(MedicineSchedule schedule) async {
    try {
      final medication = await _databaseService.getMedication(
        schedule.medicationId,
      );
      if (medication == null || !mounted) return;

      // Store this alert in notification history for the bell icon
      try {
        await NotificationService().logInAppAlert(
          medicationId: medication.id,
          eventType: 'on-time-alert',
          title: 'Medicine Time! 💊',
          body:
              "It's time to give medicine: ${medication.name} (${medication.dosage})",
        );
      } catch (_) {}

      showDialog(
        context: context,
        // No buttons; allow tap outside to dismiss
        barrierDismissible: true,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.alarm,
                    color: Colors.red.shade700,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Medicine Time!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'It\'s time to give medicine:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E88E5),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.medication,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text('Dosage: ${medication.dosage}'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text('Frequency: ${medication.frequency}'),
                        ],
                      ),
                      if (schedule.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Notes: ${schedule.notes}',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            // No action buttons by request
            actions: const [],
          );
        },
      );
    } catch (e) {
      // Ignore errors in alert display
    }
  }

  Future<void> _showMissedMedicineAlert(MedicineSchedule schedule) async {
    try {
      final medication = await _databaseService.getMedication(
        schedule.medicationId,
      );
      if (medication == null || !mounted) return;

      // Store this missed alert in notification history for the bell icon
      try {
        await NotificationService().logInAppAlert(
          medicationId: medication.id,
          eventType: 'missed-alert',
          title: 'You Missed a Dose',
          body:
              'Missed: ${medication.name} (${medication.dosage}) at ${_formatDateTime(schedule.scheduledTime)}',
        );
      } catch (_) {}

      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red.shade700,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'You Missed a Dose',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'You missed the scheduled medicine:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.medication,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text('Dosage: ${medication.dosage}'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Scheduled: ${_formatDateTime(schedule.scheduledTime)}',
                          ),
                        ],
                      ),
                      if (schedule.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Notes: ${schedule.notes}',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            actions: const [],
          );
        },
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF1E88E5),
        unselectedItemColor: Colors.grey.shade400,
        iconSize: 24,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.schedule),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.manage_accounts),
            label: 'Manage',
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
