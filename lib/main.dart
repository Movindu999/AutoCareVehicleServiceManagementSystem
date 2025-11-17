import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'main_app.dart';
import 'services/notification_service.dart';
import 'services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase only if not already initialized
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Firebase already initialized, continue
    if (!e.toString().contains('duplicate-app')) {
      rethrow;
    }
  }

  // Initialize local notifications
  try {
    await NotificationService().init();
  } catch (_) {
    // ignore notification init errors
  }

  // Initialize database service
  final db = DatabaseService();

  // On startup, ensure upcoming schedules have scheduled local notifications
  try {
    db.getAllSchedules().first.then((schedules) async {
      final now = DateTime.now();
      for (final s in schedules) {
        if (!s.isCompleted && s.scheduledTime.isAfter(now)) {
          try {
            final med = await db.getMedication(s.medicationId);
            final medName = med?.name ?? 'Medication';
            await NotificationService().scheduleMedicationReminder(
              s.id,
              medName,
              s.scheduledTime,
            );
          } catch (_) {
            // ignore individual schedule errors
          }
        }
      }
    });
  } catch (_) {
    // ignore startup scheduling errors
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediDrop - IoT Medication Delivery',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const MainApp(),
    );
  }
}
