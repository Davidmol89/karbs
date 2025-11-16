import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HelpMessageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> sendHelpMessage(String name, String description) async {
  await _firestore.collection('help_messages').add({
    'userId': _auth.currentUser?.uid,
    'userEmail': _auth.currentUser?.email,
    'userName': name,
    'description': description,
    'timestamp': FieldValue.serverTimestamp(),
    'status': 'pending',
    'readByAdmin': false,
  });
}



  Stream<QuerySnapshot> getHelpMessages() {
    return _firestore
        .collection('help_messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  Future<void> updateMessageStatus(String messageId, String status) async {
    try {
      await _firestore.collection('help_messages').doc(messageId).update({
        'status': status,
        'readByAdmin': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error al actualizar el estado del mensaje: $e');
    }
  }

  Future<bool> isAdmin(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return userDoc.data()?['role'] == 'admin';
    } catch (e) {
      return false;
    }
  }
} 