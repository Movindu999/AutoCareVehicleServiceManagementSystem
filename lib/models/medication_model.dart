class Medication {
  final String id;
  final String name;
  final String dosage;
  final String frequency;
  final String info;
  final DateTime timestamp;

  Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    this.info = '',
    required this.timestamp,
  });

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      dosage: json['dosage'] ?? '',
      frequency: json['frequency'] ?? '',
      info: json['info'] ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        json['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'info': info,
      'frequency': frequency,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  Medication copyWith({
    String? id,
    String? name,
    String? dosage,
    String? frequency,
    String? info,
    DateTime? timestamp,
  }) {
    return Medication(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      info: info ?? this.info,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

class MedicationStats {
  final int totalMedications;

  MedicationStats({required this.totalMedications});
}
