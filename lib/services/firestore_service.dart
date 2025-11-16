import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/glucose_record.dart';
import '../models/carbs_record.dart';

class FirestoreService {
  final CollectionReference glucoseRecords = FirebaseFirestore.instance.collection('glucoseRecords');
  final CollectionReference carbsRecords = FirebaseFirestore.instance.collection('carbsRecords');
  final CollectionReference usersCollection = FirebaseFirestore.instance.collection('users');
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🔹 Agregar un registro de glucosa
  Future<void> addGlucoseRecord(GlucoseRecord record, String userId) async {
    try {
      final docRef = await glucoseRecords.add({
        'userId': userId,
        'value': record.value,
        'dateTime': record.dateTime != null 
            ? Timestamp.fromDate(record.dateTime) 
            : FieldValue.serverTimestamp(),
        'timestamp': FieldValue.serverTimestamp(),
        'notes': record.notes,
      });
      await docRef.update({'id': docRef.id});
    } catch (e) {
      throw FirestoreException('Error al agregar el registro de glucosa: $e');
    }
  }

  // 🔹 Agregar un registro de carbohidratos
  Future<void> addCarbsRecord(CarbsRecord record, String userId) async {
    try {
      final docRef = await carbsRecords.add({
        'userId': userId,
        'carbs': record.carbs,
        'glucoseLevel': record.glucoseLevel,
        'insulinDose': record.insulinDose,
        'dateTime': Timestamp.fromDate(record.dateTime),
        'timestamp': FieldValue.serverTimestamp(),
      });
      await docRef.update({'id': docRef.id});
    } catch (e) {
      throw FirestoreException('Error al agregar el registro de carbohidratos: $e');
    }
  }

  // 🔹 Método para actualizar los límites de glucosa
  Future<void> updateUserGlucoseLimits(String userId, double hypoglycemia, double hyperglycemia) async {
    try {
      await usersCollection.doc(userId).update({
        'hypoglycemiaLimit': hypoglycemia,
        'hyperglycemiaLimit': hyperglycemia,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw FirestoreException("Error al actualizar los límites de glucosa: $e");
    }
  }

  // 🔹 Obtener registros de glucosa por usuario
  Stream<List<GlucoseRecord>> getGlucoseRecords(String userId) {
    return glucoseRecords
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        return GlucoseRecord(
          value: (data['value'] ?? 0).toDouble(),
          dateTime: data['dateTime'] != null 
              ? (data['dateTime'] as Timestamp).toDate()
              : DateTime.now(),
        );
      }).toList();
    });
  }

  // 🔹 Obtener registros de carbohidratos por usuario
  Stream<List<CarbsRecord>> getCarbsRecords(String userId) {
    return carbsRecords
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        return CarbsRecord(
          carbs: (data['carbs'] ?? 0).toDouble(),
          glucoseLevel: data['glucoseLevel']?.toDouble(),
          insulinDose: (data['insulinDose'] ?? 0).toDouble(),
          dateTime: data['dateTime'] != null 
              ? (data['dateTime'] as Timestamp).toDate()
              : DateTime.now(),
        );
      }).toList();
    });
  }

  // 🔹 Obtener información del usuario
  Future<Map<String, dynamic>?> getUserInfo(String userId) async {
    try {
      DocumentSnapshot userDoc = await usersCollection.doc(userId).get();
      return userDoc.exists ? userDoc.data() as Map<String, dynamic>? : null;
    } catch (e) {
      throw FirestoreException('Error al obtener información del usuario: $e');
    }
  }

  // 🔹 Eliminar un registro de glucosa
  Future<void> deleteGlucoseRecord(String recordId) async {
    try {
      await glucoseRecords.doc(recordId).delete();
    } catch (e) {
      throw FirestoreException('Error al eliminar el registro de glucosa: $e');
    }
  }

  // 🔹 Eliminar un registro de carbohidratos
  Future<void> deleteCarbsRecord(String recordId) async {
    try {
      await carbsRecords.doc(recordId).delete();
    } catch (e) {
      throw FirestoreException('Error al eliminar el registro de carbohidratos: $e');
    }
  }

  Future<void> createUser(String userId, String name, String email, String role) async {
    try {
      await usersCollection.doc(userId).set({
        'name': name,
        'email': email,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error al crear el usuario: $e');
    }
  }

 Future<void> updateUserSettings(
  String userId, {
  required String name,
  String? lastName,
  String? country,
  required double hypoglycemiaLimit,
  required double hyperglycemiaLimit,
  required double dailyDose,
  required bool isSensitiveToInsulin,
  required double correctionFactor,
  String? gender,
  bool? usesInsulin,
  String? phone,
  Timestamp? birthDate,
  double? insulinRatio, // 🔹 NUEVO PARAMETRO

}) async {
  try {
    await _firestore.collection('users').doc(userId).update({
      'name': name,
      if (lastName != null) 'lastName': lastName,
      if (country != null) 'country': country,
      'hypoglycemiaLimit': hypoglycemiaLimit,
      'hyperglycemiaLimit': hyperglycemiaLimit,
      'dailyDose': dailyDose,
      'isSensitiveToInsulin': isSensitiveToInsulin,
      'correctionFactor': correctionFactor,
      'gender':gender,
      'phone':phone,
      'usesInsulin':usesInsulin,
      'birthDate':birthDate,
      'insulinRatio':insulinRatio,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  } catch (e) {
    throw Exception('Error al actualizar la configuración del usuario: $e');
  }
}

}

class FirestoreException implements Exception {
  final String message;
  FirestoreException(this.message);
  @override
  String toString() => message;
}