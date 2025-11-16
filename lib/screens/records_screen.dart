import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:karbs/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karbs/services/firestore_service.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  _RecordsScreenState createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  late TabController _tabController;

  final List<String> _tabs = ["Glucosa", "Carbohidratos", "Insulina"];
  final List<IconData> _icons = [Icons.water_drop, Icons.restaurant, Icons.medication];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
          backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          "Registros",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: AppColors.primaryColor,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          onTap: (index) => setState(() => _selectedTab = index),
          tabs: List.generate(_tabs.length, (index) => Tab(
            icon: Icon(_icons[index]),
            text: _tabs[index],
          )),
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecordsList(),
          _buildRecordsList(),
          _buildInsulinRecordsList(),
        ],
      ),
    );
  }

  Widget _buildRecordsList() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) {
      return const Center(child: Text("Usuario no autenticado"));
    }

    String collection = _selectedTab == 0 ? "glucoseRecords" : "carbsRecords";

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(collection)
          .where('userId', isEqualTo: currentUserId)
          .orderBy("dateTime", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_selectedTab == 0 ? Icons.water_drop : Icons.restaurant, 
                    size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  "No hay registros disponibles", 
                  style: GoogleFonts.poppins(
                    fontSize: 16, 
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final dateTime = (data['dateTime'] as Timestamp).toDate();
            final formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(dateTime);

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: Icon(
                  _selectedTab == 0 ? Icons.water_drop : Icons.restaurant,
                  color: AppColors.primaryColor,
                ),
                title: Text(
                  _selectedTab == 0 
                      ? "${data['value'] ?? 'N/A'} mg/dL"
                      : "${data['carbs'] ?? 'N/A'} g",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  formattedDate,
                  style: GoogleFonts.poppins(),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.delete),
                      color: Colors.red,
                      onPressed: () => _showDeleteConfirmation(context, doc.id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.info),
                      color: AppColors.primaryColor,
                      onPressed: () => _showRecordDetails(context, data, formattedDate),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInsulinRecordsList() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) {
      return const Center(child: Text("Usuario no autenticado"));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('carbsRecords')
          .where('userId', isEqualTo: currentUserId)
          .orderBy("dateTime", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.medication, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  "No hay registros de insulina disponibles", 
                  style: GoogleFonts.poppins(
                    fontSize: 16, 
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final dateTime = (data['dateTime'] as Timestamp).toDate();
            final formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(dateTime);

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: Icon(
                  Icons.medication,
                  color: AppColors.primaryColor,
                ),
                title: Text(
                  "${data['insulinDose']?.toStringAsFixed(1) ?? 'N/A'} unidades",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Carbohidratos: ${data['carbs'] ?? 'N/A'} g",
                      style: GoogleFonts.poppins(),
                    ),
                    Text(
                      formattedDate,
                      style: GoogleFonts.poppins(),
                    ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.delete),
                      color: Colors.red,
                      onPressed: () => _showDeleteConfirmation(context, doc.id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.info),
                      color: AppColors.primaryColor,
                      onPressed: () => _showRecordDetails(context, data, formattedDate),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDeleteConfirmation(BuildContext context, String recordId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          "Confirmar Eliminación",
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        content: Text(
          "¿Estás seguro de que deseas eliminar este registro? Esta acción no se puede deshacer.",
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              "Cancelar",
              style: GoogleFonts.poppins(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text(
              "Eliminar",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        if (_selectedTab == 0) {
          await FirestoreService().deleteGlucoseRecord(recordId);
        } else {
          await FirestoreService().deleteCarbsRecord(recordId);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Registro eliminado correctamente",
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Error al eliminar el registro: $e",
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _showRecordDetails(BuildContext context, Map<String, dynamic> data, String formattedDate) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Detalles del Registro",
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            _buildDetailRow(
              "Valor", 
              _selectedTab == 0 
                  ? "${data['value'] ?? 'N/A'} mg/dL"
                  : "${data['carbs'] ?? 'N/A'} g"
            ),
            if (_selectedTab == 1)
              _buildDetailRow(
                "Insulina",
                "${data['insulinDose']?.toStringAsFixed(1) ?? 'N/A'} unidades"
              ),
            _buildDetailRow("Fecha", formattedDate),
            if (data['notes'] != null && data['notes'].isNotEmpty)
              _buildDetailRow("Notas", data['notes']),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(fontSize: 16),
          ),
        ],
      ),
    );
  }
}
