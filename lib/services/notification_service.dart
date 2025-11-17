import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/medication_model.dart';

class NotificationService {
  NotificationService._privateConstructor();
  static final NotificationService _instance =
      NotificationService._privateConstructor();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final DatabaseReference _notificationsRef = FirebaseDatabase.instance.ref(
    'notificationHistory',
  );

  Future<void> init() async {
    // On Android 13+ we need to request POST_NOTIFICATIONS at runtime.
    if (Platform.isAndroid) {
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        try {
          await Permission.notification.request();
        } catch (_) {
          // ignore request errors; permission may be handled by OS
        }
      }
    }
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestSoundPermission: true,
          requestBadgePermission: true,
          requestAlertPermission: true,
        );

    final InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _flutterLocalNotificationsPlugin.initialize(settings);

    // Initialize timezone package
    try {
      tzdata.initializeTimeZones();
      // Use system timezone (UTC as fallback)
      tz.setLocalLocation(tz.UTC);
    } catch (_) {
      // ignore timezone init errors
    }
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', enabled);
  }

  Future<bool> notificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('notifications_enabled') ?? true;
  }

  Future<void> cancelNotificationForMedication(String medicationId) async {
    final id = medicationId.hashCode;
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  /// Schedule a one-time medication reminder for a specific schedule.
  /// Uses [scheduleId] as the notification id so multiple schedules for the
  /// same medication do not conflict.
  Future<void> scheduleMedicationReminder(
    String scheduleId,
    String medicationName,
    DateTime scheduled,
  ) async {
    final enabled = await notificationsEnabled();
    if (!enabled) return;

    final id = scheduleId.hashCode;

    // Convert scheduled time to UTC and schedule using UTC zone to avoid
    // issues when a local timezone name is not available on all platforms.
    await _flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      'Medicine Time! 💊',
      'It\'s time to give medicine: $medicationName',
      tz.TZDateTime.from(scheduled.toUtc(), tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medidrop_reminders',
          'MediDrop Reminders',
          channelDescription: 'Scheduled medication reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// Cancel a scheduled reminder by schedule id.
  Future<void> cancelNotificationForSchedule(String scheduleId) async {
    final id = scheduleId.hashCode;
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<void> showMedicationDelivered(Medication med) async {
    final enabled = await notificationsEnabled();
    if (!enabled) return;

    final when = DateTime.now();
    final formatted =
        '${when.year}-${when.month.toString().padLeft(2, '0')}-'
        '${when.day.toString().padLeft(2, '0')} '
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    final title = 'Medicine Delivered ✓';
    final body = '${med.name} (${med.dosage}) delivered at $formatted';
    await showNotification(med.id.hashCode, title, body);
    await _logNotificationEvent(med.id, 'delivered', title, body);
  }

  Future<void> showMedicationMissed(Medication med) async {
    final enabled = await notificationsEnabled();
    if (!enabled) return;

    final when = DateTime.now();
    final formatted =
        '${when.year}-${when.month.toString().padLeft(2, '0')}-'
        '${when.day.toString().padLeft(2, '0')} '
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    final title = 'Medicine Not Given ✗';
    final body = '${med.name} (${med.dosage}) was not given at $formatted';
    await showNotification(med.id.hashCode, title, body);
    await _logNotificationEvent(med.id, 'missed', title, body);
  }

  Future<void> _logNotificationEvent(
    String medicationId,
    String eventType,
    String title,
    String body,
  ) async {
    try {
      // Persist to Firebase Realtime Database (ONLY body + eventType)
      try {
        // Avoid duplicates by checking for existing record with same body & type
        final snap = await _notificationsRef
            .orderByChild('body')
            .equalTo(body)
            .limitToFirst(1)
            .get();
        bool exists = false;
        if (snap.exists && snap.value is Map) {
          final data = Map<String, dynamic>.from(snap.value as Map);
          for (final value in data.values) {
            try {
              final m = Map<String, dynamic>.from(value as Map);
              if ((m['eventType'] ?? '') == eventType) {
                exists = true;
                break;
              }
            } catch (_) {}
          }
        }
        if (!exists) {
          await _notificationsRef.push().set({
            'eventType': eventType,
            'body': body,
          });
        }
      } catch (_) {
        // ignore firebase write errors; fallback still kept locally
      }
      // Also log locally as a fallback (avoid duplicates by eventType+body)
      final prefs = await SharedPreferences.getInstance();
      final history = prefs.getStringList('notification_history') ?? <String>[];
      final now = DateTime.now().toIso8601String();
      final already = history.any((e) {
        final parts = e.split('|');
        return parts.length >= 5 && parts[2] == eventType && parts[4] == body;
      });
      if (!already) {
        final localEntry = '$now|$medicationId|$eventType|$title|$body';
        if (history.length >= 50) {
          history.removeAt(0);
        }
        history.add(localEntry);
        await prefs.setStringList('notification_history', history);
      }
    } catch (_) {
      // ignore logging errors
    }
  }

  Future<List<Map<String, String>>> getNotificationHistory() async {
    try {
      // Always include local history as fallback/merge source
      final prefs = await SharedPreferences.getInstance();
      final local = prefs.getStringList('notification_history') ?? <String>[];
      final List<Map<String, String>> combined = local.reversed
          .map((entry) {
            final parts = entry.split('|');
            if (parts.length < 5) return <String, String>{};
            return {
              'timestamp': parts[0],
              'medicationId': parts[1],
              'eventType': parts[2],
              'title': parts[3],
              'body': parts[4],
            };
          })
          .where((m) => m.isNotEmpty)
          .toList();

      // Try to fetch from Firebase and merge
      try {
        final snap = await _notificationsRef.limitToLast(100).get();
        if (snap.exists && snap.value is Map) {
          final data = Map<String, dynamic>.from(snap.value as Map);
          for (final value in data.values) {
            try {
              final m = Map<String, dynamic>.from(value as Map);
              combined.add({
                'timestamp': '', // not stored remotely
                'medicationId': '', // omitted per request
                'eventType': (m['eventType'] ?? '').toString(),
                'title': '', // omitted per request
                'body': (m['body'] ?? '').toString(),
              });
            } catch (_) {}
          }
        }
      } catch (_) {
        // network/Firebase read failure ignored; rely on local
      }

      // De-duplicate by eventType + body and sort by timestamp desc
      final byKey = <String, Map<String, String>>{};
      for (final e in combined) {
        final key = '${e['eventType']}|${e['body']}';
        final existing = byKey[key];
        if (existing == null) {
          byKey[key] = e;
        } else {
          // Prefer entry with a non-empty timestamp/title (local) over remote-only
          final existingHasTs = (existing['timestamp'] ?? '').isNotEmpty;
          final currentHasTs = (e['timestamp'] ?? '').isNotEmpty;
          if (!existingHasTs && currentHasTs) {
            byKey[key] = e;
          }
        }
      }
      final unique = byKey.values.toList();
      unique.sort((a, b) {
        final ta =
            DateTime.tryParse(a['timestamp'] ?? '')?.millisecondsSinceEpoch ??
            0;
        final tb =
            DateTime.tryParse(b['timestamp'] ?? '')?.millisecondsSinceEpoch ??
            0;
        return tb.compareTo(ta);
      });

      return unique;
    } catch (_) {
      return [];
    }
  }

  Future<void> clearNotificationHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('notification_history');
    } catch (_) {
      // ignore clear errors
    }
  }

  // Public helper to record an in-app alert into history for the bell icon
  Future<void> logInAppAlert({
    required String medicationId,
    required String eventType, // e.g., 'on-time-alert' | 'missed-alert'
    required String title,
    required String body,
  }) async {
    await _logNotificationEvent(medicationId, eventType, title, body);
  }

  Future<void> showNotification(int id, String title, String body) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'medidrop_channel',
          'MediDrop Notifications',
          channelDescription: 'Notifications for medication delivery status',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    await _flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      platformDetails,
    );
  }
}
