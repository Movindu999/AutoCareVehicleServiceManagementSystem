class MedicineSchedule {
  final String id;
  final String medicationId;
  final DateTime scheduledTime;
  final bool isCompleted; // true when filled (on-time or late)
  final bool isLateGiven; // distinguishes late given vs on-time
  final bool isMissed; // explicit user-marked missed
  final DateTime? givenTime; // actual time dose was given (PC time)
  final String notes;

  MedicineSchedule({
    required this.id,
    required this.medicationId,
    required this.scheduledTime,
    required this.isCompleted,
    required this.isLateGiven,
    required this.isMissed,
    this.givenTime,
    this.notes = '',
  });

  factory MedicineSchedule.fromJson(Map<String, dynamic> json) {
    return MedicineSchedule(
      id: json['id'] ?? '',
      medicationId: json['medicationId'] ?? '',
      scheduledTime: DateTime.fromMillisecondsSinceEpoch(
        json['scheduledTime'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
      isCompleted: json['isCompleted'] ?? false,
      isLateGiven: json['isLateGiven'] ?? false,
      isMissed: json['isMissed'] ?? false,
      givenTime: json['givenTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['givenTime'])
          : null,
      notes: json['notes'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'medicationId': medicationId,
      'scheduledTime': scheduledTime.millisecondsSinceEpoch,
      'isCompleted': isCompleted,
      'isLateGiven': isLateGiven,
      'isMissed': isMissed,
      'givenTime': givenTime?.millisecondsSinceEpoch,
      'notes': notes,
    };
  }

  MedicineSchedule copyWith({
    String? id,
    String? medicationId,
    DateTime? scheduledTime,
    bool? isCompleted,
    bool? isLateGiven,
    bool? isMissed,
    DateTime? givenTime,
    String? notes,
  }) {
    return MedicineSchedule(
      id: id ?? this.id,
      medicationId: medicationId ?? this.medicationId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      isCompleted: isCompleted ?? this.isCompleted,
      isLateGiven: isLateGiven ?? this.isLateGiven,
      isMissed: isMissed ?? this.isMissed,
      givenTime: givenTime ?? this.givenTime,
      notes: notes ?? this.notes,
    );
  }
}
