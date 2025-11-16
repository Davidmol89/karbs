import 'package:cloud_firestore/cloud_firestore.dart';

class CarbsRecord {
  final double carbs;
  final double? glucoseLevel;
  final double insulinDose;
  final DateTime dateTime;

  CarbsRecord({
    required this.carbs,
    this.glucoseLevel,
    required this.insulinDose,
    required this.dateTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'carbs': carbs,
      'glucoseLevel': glucoseLevel,
      'insulinDose': insulinDose,
      'dateTime': Timestamp.fromDate(dateTime),
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  factory CarbsRecord.fromMap(Map<String, dynamic> data) {
    return CarbsRecord(
      carbs: (data['carbs'] as num).toDouble(),
      glucoseLevel: data['glucoseLevel']?.toDouble(),
      insulinDose: (data['insulinDose'] as num).toDouble(),
      dateTime: (data['dateTime'] as Timestamp).toDate(),
    );
  }

  @override
  String toString() {
    return 'CarbsRecord(carbs: $carbs, glucoseLevel: $glucoseLevel, insulinDose: $insulinDose, dateTime: $dateTime)';
  }
}