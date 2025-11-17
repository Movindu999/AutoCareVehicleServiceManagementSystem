import 'package:flutter/material.dart';
import '../models/medication_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import 'add_medication_screen.dart';
import 'medication_details_screen.dart';
import 'settings_screen.dart';
import '../widgets/status_indicator.dart';
import '../widgets/stat_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _databaseService = DatabaseService();
  late Stream<List<Medication>> _medicationsStream;
  late Stream<bool> _connectionStream;

  @override
  void initState() {
    super.initState();
    _medicationsStream = _databaseService.getMedicationsStream();
    _connectionStream = _databaseService.getConnectionStream();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'MediDrop',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Manage',
            icon: const Icon(Icons.manage_accounts),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Test notification',
            icon: const Icon(Icons.notifications),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await NotificationService().showNotification(
                DateTime.now().millisecondsSinceEpoch & 0x7fffffff,
                'MediDrop Test',
                'This is a test notification from the app',
              );
              messenger.showSnackBar(
                const SnackBar(content: Text('Test notification sent')),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: StreamBuilder<bool>(
              stream: _connectionStream,
              builder: (context, snapshot) {
                final isConnected = snapshot.data ?? false;
                return StatusIndicator(isConnected: isConnected);
              },
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Medication>>(
        stream: _medicationsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final medications = snapshot.data ?? [];

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _medicationsStream = _databaseService.getMedicationsStream();
              });
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Statistics Cards
                    _buildStatisticsSection(medications),
                    const SizedBox(height: 24),

                    // Medications List Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Active Medications',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${medications.length}',
                            style: TextStyle(
                              color: Colors.blue.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Medications List
                    if (medications.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.inbox_outlined,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No medications yet',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add your first medication to get started',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: medications.length,
                        itemBuilder: (context, index) {
                          final med = medications[index];
                          return _buildMedicationCard(context, med);
                        },
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddMedicationScreen(),
            ),
          ).then((value) {
            if (value == true) {
              setState(() {
                _medicationsStream = _databaseService.getMedicationsStream();
              });
            }
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Medication'),
      ),
    );
  }

  Widget _buildStatisticsSection(List<Medication> medications) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: [
        StatCard(
          label: 'Total',
          value: medications.length.toString(),
          icon: Icons.medication,
          color: Colors.blue,
        ),
        StatCard(
          label: 'Active',
          value: medications.length.toString(),
          icon: Icons.check_circle,
          color: Colors.green,
        ),
        StatCard(
          label: 'This Week',
          value: medications.length.toString(),
          icon: Icons.calendar_today,
          color: Colors.orange,
        ),
        StatCard(
          label: 'Scheduled',
          value: medications.length.toString(),
          icon: Icons.schedule,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildMedicationCard(BuildContext context, Medication med) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.medication, color: Colors.blue),
        ),
        title: Text(
          med.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Dosage: ${med.dosage}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            Text(
              'Frequency: ${med.frequency}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          color: Colors.grey.shade400,
          size: 16,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MedicationDetailsScreen(medication: med),
            ),
          ).then((value) {
            if (value == true) {
              setState(() {
                _medicationsStream = _databaseService.getMedicationsStream();
              });
            }
          });
        },
      ),
    );
  }
}
