import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../services/database_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _notificationService = NotificationService();
  final _databaseService = DatabaseService();
  static const int _graceMinutes = 10;

  late Future<_UsageStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  Future<void> _refresh() async {
    setState(() {
      _statsFuture = _loadStats();
    });
  }

  Future<_UsageStats> _loadStats() async {
    // Fetch schedules and notification history
    final schedules = await _databaseService.getAllSchedules().first;
    final now = DateTime.now();

    // Helper classification per schedule
    int todayComplete = 0, todayLate = 0, todayMissed = 0;
    // Last 7 days (including today)
    final dailyBuckets = <DateTime, _DayCount>{};
    for (int i = 0; i < 7; i++) {
      final day = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: i));
      dailyBuckets[day] = _DayCount(day: day);
    }

    for (final s in schedules) {
      final dayKey = DateTime(
        s.scheduledTime.year,
        s.scheduledTime.month,
        s.scheduledTime.day,
      );
      final bucket = dailyBuckets[dayKey];
      if (bucket == null) continue; // outside 7 day window

      final gracePassed = s.scheduledTime
          .add(const Duration(minutes: _graceMinutes))
          .isBefore(now);

      if (s.isMissed) {
        bucket.missed++;
        if (dayKey == DateTime(now.year, now.month, now.day)) todayMissed++;
      } else if (s.isCompleted) {
        if (s.isLateGiven) {
          bucket.late++;
          if (dayKey == DateTime(now.year, now.month, now.day)) todayLate++;
        } else {
          bucket.complete++;
          if (dayKey == DateTime(now.year, now.month, now.day)) todayComplete++;
        }
      } else if (gracePassed) {
        // Auto missed if grace passed and neither completed nor manually missed yet
        bucket.missed++;
        if (dayKey == DateTime(now.year, now.month, now.day)) todayMissed++;
      }
    }

    // Build ordered list (reverse chronological -> show recent first visually)
    final orderedDays = dailyBuckets.values.toList()
      ..sort((a, b) => a.day.compareTo(b.day)); // ascending

    return _UsageStats(
      todayComplete: todayComplete,
      todayLate: todayLate,
      todayMissed: todayMissed,
      last7Days: orderedDays,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'History',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<_UsageStats>(
          future: _statsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView(
                children: const [
                  SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              );
            }
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text('Error loading stats: ${snapshot.error}'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _refresh,
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            final stats = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionTitle('Daily Progress'),
                _buildDailyProgress(stats),
                const SizedBox(height: 24),
                _buildSectionTitle('Weekly Progress (Last 7 Days)'),
                _buildWeeklyProgress(stats),
                const SizedBox(height: 24),
                _buildLegend(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildDailyProgress(_UsageStats stats) {
    final total = stats.todayComplete + stats.todayLate + stats.todayMissed;
    if (total == 0) {
      return _emptyCard('No data for today yet');
    }
    double cPct = stats.todayComplete / total;
    double lPct = stats.todayLate / total;
    double mPct = stats.todayMissed / total;
    final today = DateTime.now();
    return InkWell(
      onTap: () =>
          _showDayDetails(DateTime(today.year, today.month, today.day)),
      borderRadius: BorderRadius.circular(16),
      child: _statsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProgressBar(cPct, lPct, mPct),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _pill('Complete: ${stats.todayComplete}', Colors.green),
                _pill('Late: ${stats.todayLate}', Colors.orange),
                _pill('Missed: ${stats.todayMissed}', Colors.red),
                _pill('Total: $total', Colors.blueGrey),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(double c, double l, double m) {
    return Container(
      height: 22,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.grey.shade200,
      ),
      child: Row(
        children: [
          if (c > 0) _segment(c, Colors.green),
          if (l > 0) _segment(l, Colors.orange),
          if (m > 0) _segment(m, Colors.red),
        ],
      ),
    );
  }

  Widget _segment(double pct, Color color) {
    return Expanded(
      flex: (pct * 1000).round(),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildWeeklyProgress(_UsageStats stats) {
    if (stats.last7Days.every((d) => d.total == 0)) {
      return _emptyCard('No data for the last 7 days');
    }
    return _statsCard(
      child: Column(
        children: stats.last7Days.map((d) {
          final total = d.total;
          double c = total == 0 ? 0 : d.complete / total;
          double l = total == 0 ? 0 : d.late / total;
          double m = total == 0 ? 0 : d.missed / total;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => _showDayDetails(d.day),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(
                      _dayLabel(d.day),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(child: _buildProgressBar(c, l, m)),
                  const SizedBox(width: 8),
                  Text(
                    '${d.complete}/${d.late}/${d.missed}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _dayLabel(DateTime d) {
    final today = DateTime.now();
    final base = DateTime(today.year, today.month, today.day);
    if (d == base) return 'Today';
    if (d == base.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${d.day}/${d.month}';
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color.darken(),
        ),
      ),
    );
  }

  Widget _statsCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _emptyCard(String message) {
    return _statsCard(
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: Colors.grey.shade600)),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _legendItem(Colors.green, 'Complete'),
        _legendItem(Colors.orange, 'Late (completed after grace)'),
        _legendItem(Colors.red, 'Missed (not completed after grace)'),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Future<void> _showDayDetails(DateTime day) async {
    final base = DateTime(day.year, day.month, day.day);
    final next = base.add(const Duration(days: 1));

    // Pull fresh data to reflect latest actions
    final schedules = await _databaseService.getAllSchedules().first;
    final history = await _notificationService.getNotificationHistory();

    // Build delivered map per medicationId with times on this day only
    final deliveredMap = <String, List<DateTime>>{};
    for (final h in history) {
      final type = (h['eventType'] ?? '').toLowerCase();
      if (type == 'delivered') {
        final medId = h['medicationId'] ?? '';
        final tsRaw = h['timestamp'] ?? '';
        try {
          final ts = DateTime.parse(tsRaw);
          if (ts.isAfter(base) && ts.isBefore(next)) {
            deliveredMap.putIfAbsent(medId, () => []).add(ts);
          }
        } catch (_) {}
      }
    }
    // Sort delivered times ascending per med
    deliveredMap.forEach((key, list) => list.sort());

    // Select schedules that fall on this day (by scheduled date)
    final daySchedules =
        schedules
            .where(
              (s) =>
                  s.scheduledTime.isAfter(base) &&
                  s.scheduledTime.isBefore(next),
            )
            .toList()
          ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _dayLabel(base),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: daySchedules.isEmpty
                      ? Center(
                          child: Text(
                            'No schedules on this day',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : ListView.builder(
                          itemCount: daySchedules.length,
                          itemBuilder: (context, index) {
                            final s = daySchedules[index];
                            return FutureBuilder(
                              future: _databaseService.getMedication(
                                s.medicationId,
                              ),
                              builder: (context, snapshot) {
                                final medName =
                                    snapshot.data?.name ?? 'Medication';
                                final dosage = snapshot.data?.dosage ?? '';
                                final freq = snapshot.data?.frequency ?? '';
                                final info = snapshot.data?.info ?? '';

                                // Match delivered time for this specific schedule (first delivered after scheduled)
                                DateTime? delivered;
                                final list = deliveredMap[s.medicationId] ?? [];
                                for (final t in list) {
                                  if (t.isAfter(s.scheduledTime) ||
                                      t.isAtSameMomentAs(s.scheduledTime)) {
                                    delivered = t;
                                    // consume this delivered time so it won't match another earlier schedule
                                    list.remove(t);
                                    break;
                                  }
                                }

                                String status;
                                Color statusColor;
                                if (s.isMissed) {
                                  status = 'Missed';
                                  statusColor = Colors.red;
                                } else if (s.isCompleted) {
                                  if (s.isLateGiven) {
                                    status = 'Late';
                                    statusColor = Colors.orange;
                                  } else {
                                    status = 'Complete';
                                    statusColor = Colors.green;
                                  }
                                } else {
                                  final now = DateTime.now();
                                  final gracePassed = now.isAfter(
                                    s.scheduledTime.add(
                                      const Duration(minutes: _graceMinutes),
                                    ),
                                  );
                                  if (gracePassed) {
                                    status = 'Missed';
                                    statusColor = Colors.red;
                                  } else {
                                    status = 'Pending';
                                    statusColor = Colors.blueGrey;
                                  }
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            medName,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withOpacity(
                                                0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: statusColor.withOpacity(
                                                  0.4,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              status,
                                              style: TextStyle(
                                                color: statusColor,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.schedule,
                                            size: 16,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Scheduled: ${_formatDateTime(s.scheduledTime)}',
                                            style: TextStyle(
                                              color: Colors.grey.shade700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if ((s.givenTime ?? delivered) !=
                                          null) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.check_circle,
                                              size: 16,
                                              color: Colors.green,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Given: ${_formatDateTime(s.givenTime ?? delivered!)}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          if (dosage.isNotEmpty)
                                            _pill(
                                              'Dosage: $dosage',
                                              Colors.blue,
                                            ),
                                          if (freq.isNotEmpty)
                                            _pill('Freq: $freq', Colors.purple),
                                        ],
                                      ),
                                      if (info.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          'Info: $info',
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                      if (s.notes.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          'Schedule note: ${s.notes}',
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// Simple day counts holder
class _DayCount {
  final DateTime day;
  int complete = 0;
  int late = 0;
  int missed = 0;
  _DayCount({required this.day});
  int get total => complete + late + missed;
}

class _UsageStats {
  final int todayComplete;
  final int todayLate;
  final int todayMissed;
  final List<_DayCount> last7Days;
  _UsageStats({
    required this.todayComplete,
    required this.todayLate,
    required this.todayMissed,
    required this.last7Days,
  });
}

// Extension for darker shades
extension _ColorExt on Color {
  Color darken([double amount = .24]) {
    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }
}
