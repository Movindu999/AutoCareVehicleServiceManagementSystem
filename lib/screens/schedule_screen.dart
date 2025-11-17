import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/schedule_model.dart';
import '../models/medication_model.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final _databaseService = DatabaseService();

  ButtonStyle _outlinedStyle(Color color) {
    return OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
    ).copyWith(
      foregroundColor: MaterialStateProperty.resolveWith(
        (states) => states.contains(MaterialState.disabled)
            ? Colors.grey.shade400
            : color,
      ),
      side: MaterialStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(MaterialState.disabled)
              ? Colors.grey.shade300
              : color,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Schedule',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<MedicineSchedule>>(
        stream: _databaseService.getAllSchedules(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final allSchedules = snapshot.data ?? [];
          // Sort schedules so that the nearest upcoming times appear first,
          // followed by past times. Upcoming are ordered ascending; past are
          // ordered by most recent first.
          final now = DateTime.now();
          final upcoming =
              allSchedules.where((s) => !s.scheduledTime.isBefore(now)).toList()
                ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
          final past =
              allSchedules.where((s) => s.scheduledTime.isBefore(now)).toList()
                ..sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));
          final schedules = <MedicineSchedule>[...upcoming, ...past];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Scheduled Medications',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (schedules.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No scheduled medications',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: schedules.length,
                    itemBuilder: (context, index) {
                      final schedule = schedules[index];
                      return _buildScheduleCard(schedule);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildScheduleCard(MedicineSchedule schedule) {
    final isCompleted = schedule.isCompleted;
    final isMissed = schedule.isMissed;
    final isLateGiven = schedule.isLateGiven;
    final scheduledTime = schedule.scheduledTime;
    final now = DateTime.now();
    final bool isLate = now.isAfter(
      scheduledTime.add(const Duration(minutes: 10)),
    );
    final bool isDue = !now.isBefore(scheduledTime); // now >= scheduled time

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: isCompleted ? Colors.green.shade300 : Colors.grey.shade200,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<Medication?>(
            future: _databaseService.getMedication(schedule.medicationId),
            builder: (context, medSnap) {
              final medName = medSnap.data?.name ?? 'Unknown Medicine';
              final dosage = medSnap.data?.dosage ?? '';
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (dosage.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Dosage: $dosage',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(
                      isMissed
                          ? 'Missed'
                          : isCompleted
                          ? (isLateGiven ? 'Late given' : 'Completed')
                          : 'Pending',
                    ),
                    backgroundColor: isMissed
                        ? Colors.red.shade100
                        : isCompleted
                        ? (isLateGiven
                              ? Colors.deepOrange.shade100
                              : Colors.green.shade100)
                        : Colors.orange.shade100,
                    labelStyle: TextStyle(
                      color: isMissed
                          ? Colors.red.shade800
                          : isCompleted
                          ? (isLateGiven
                                ? Colors.deepOrange.shade800
                                : Colors.green.shade800)
                          : Colors.orange.shade800,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Text(
                _formatDateTime(scheduledTime),
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          if (schedule.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Notes: ${schedule.notes}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!isCompleted && !isMissed)
                OutlinedButton(
                  style: _outlinedStyle(const Color(0xFF1E88E5)),
                  onPressed: isDue
                      ? () async {
                          await _databaseService.markScheduleCompleted(
                            schedule.id,
                          );
                        }
                      : null,
                  child: Text(
                    isLate ? 'Late Dosage Fill Bottle' : 'Fill Bottle',
                  ),
                ),
              if (!isCompleted && !isMissed && isLate) ...[
                const SizedBox(width: 12),
                OutlinedButton(
                  style: _outlinedStyle(Colors.deepOrange),
                  onPressed: () async {
                    await DatabaseService().markScheduleMissed(schedule.id);
                  },
                  child: const Text('Missed'),
                ),
              ],
              const SizedBox(width: 12),
              OutlinedButton(
                style: _outlinedStyle(Colors.red),
                onPressed: () async {
                  await _databaseService.deleteSchedule(schedule.id);
                },
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
