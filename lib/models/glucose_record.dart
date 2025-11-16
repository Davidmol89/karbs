import 'package:cloud_firestore/cloud_firestore.dart';

class GlucoseRecord {
  final double value;
  final DateTime dateTime;
  final String? notes;

  GlucoseRecord({
    required this.value,
    required this.dateTime,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'value': value,
      'dateTime': Timestamp.fromDate(dateTime),
      'notes': notes,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  factory GlucoseRecord.fromMap(Map<String, dynamic> data) {
    return GlucoseRecord(
      value: (data['value'] as num).toDouble(),
      dateTime: (data['dateTime'] as Timestamp).toDate(),
      notes: data['notes'] as String?,
    );
  }

  @override
  String toString() {
    return 'GlucoseRecord(value: $value, dateTime: $dateTime, notes: $notes)';
  }
}