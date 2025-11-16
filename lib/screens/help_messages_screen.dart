import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:karbs/services/help_message_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karbs/utils/constants.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HelpMessagesScreen extends StatefulWidget {
  const HelpMessagesScreen({super.key});

  @override
  State<HelpMessagesScreen> createState() => _HelpMessagesScreenState();
}

class _HelpMessagesScreenState extends State<HelpMessagesScreen> {
  final helpMessageService = HelpMessageService();
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final isAdmin = await helpMessageService.isAdmin(user.uid);
      if (mounted) {
        setState(() {
          _isAdmin = isAdmin;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
                automaticallyImplyLeading: false,

        title: Text(
          'Mensajes de Ayuda',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColors.primaryColor,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: helpMessageService.getHelpMessages(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error al cargar los mensajes: ${snapshot.error}',
                style: GoogleFonts.poppins(),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final messages = snapshot.data?.docs ?? [];

          if (messages.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.support_agent, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No hay mensajes disponibles',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final message = messages[index].data() as Map<String, dynamic>;
              final timestamp = message['timestamp'] as Timestamp?;
              final date = timestamp?.toDate();
              final formattedDate = date != null
                  ? DateFormat('dd/MM/yyyy HH:mm').format(date)
                  : 'Fecha no disponible';

              return Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                margin: const EdgeInsets.only(bottom: 16),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primaryColor,
                    child: Text(
                      message['userName'][0].toUpperCase(),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    message['userName'],
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    formattedDate,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (message['readByAdmin'] == false)
                        const Icon(
                          Icons.circle,
                          color: Colors.red,
                          size: 12,
                        ),
                      const SizedBox(width: 8),
                      Chip(
                        label: Text(
                          message['status'] == 'pending' ? 'Pendiente' : 'Resuelto',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        backgroundColor: message['status'] == 'pending'
                            ? Colors.orange
                            : Colors.green,
                      ),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Descripción:',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            message['description'],
                            style: GoogleFonts.poppins(),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Correo: ${message['userEmail']}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (_isAdmin) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: Text(
                                          'Actualizar Estado',
                                          style: GoogleFonts.poppins(),
                                        ),
                                        content: Text(
                                          'Seleccione el nuevo estado del mensaje',
                                          style: GoogleFonts.poppins(),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () {
                                              helpMessageService.updateMessageStatus(
                                                messages[index].id,
                                                'resolved',
                                              );
                                              Navigator.pop(context);
                                            },
                                            child: Text(
                                              'Marcar como Resuelto',
                                              style: GoogleFonts.poppins(),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              helpMessageService.updateMessageStatus(
                                                messages[index].id,
                                                'pending',
                                              );
                                              Navigator.pop(context);
                                            },
                                            child: Text(
                                              'Marcar como Pendiente',
                                              style: GoogleFonts.poppins(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Actualizar Estado',
                                    style: GoogleFonts.poppins(
                                      color: AppColors.primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
} 