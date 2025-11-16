import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karbs/screens/admin_recommendations_screen.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  bool _isAdmin = false;
  List<bool> _expanded = [];

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (mounted) {
        setState(() {
          _isAdmin = doc.data()?['role'] == 'admin';
        });
      }
    }
  }

  void _openAddScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AdminRecommendationsScreen()),
    );
  }

  void _openEditScreen(String id, Map<String, dynamic> data) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminRecommendationsScreen(
          recommendationId: id,
          existingData: data,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(         
       backgroundColor: const Color.fromARGB(255, 255, 255, 255),

      appBar: AppBar(
                automaticallyImplyLeading: false,

        title: Text('Recomendaciones', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        actions: _isAdmin
            ? [
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Nueva Recomendación',
                  onPressed: _openAddScreen,
                )
              ]
            : null,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('recommendations')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al cargar recomendaciones'));
          }

          if (!snapshot.hasData || snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (_expanded.length != docs.length) {
            _expanded = List.generate(docs.length, (_) => false);
          }

          if (docs.isEmpty) {
            return const Center(child: Text('No hay recomendaciones disponibles.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final title = data['title'] ?? 'Sin título';
              final description = data['description'] ?? '';
              final colorHex = data['colorHex'] ?? '#E0F7FA';
              final iconName = data['iconName'] ?? 'favorite';
              final imageUrl = data['imageUrl'] ?? '';

              final baseColor = _hexToColor(colorHex);
              final cardColor = baseColor.withOpacity(0.2);
              final icon = _iconFromName(iconName);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: baseColor.withOpacity(0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
onTap: () {
  setState(() {
    for (int i = 0; i < _expanded.length; i++) {
      _expanded[i] = i == index ? !_expanded[i] : false;
    }
  });
},

                  onLongPress: _isAdmin ? () => _openEditScreen(doc.id, data) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(icon, size: 28, color: baseColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                title,
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: baseColor,
                                ),
                              ),
                            ),
                            Icon(
                              _expanded[index] ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                              color: baseColor,
                            ),
                            if (_isAdmin)
                              IconButton(
                                icon: const Icon(Icons.edit, size: 20),
                                color: baseColor,
                                onPressed: () => _openEditScreen(doc.id, data),
                              ),
                          ],
                        ),
                        if (_expanded[index]) ...[
                          const SizedBox(height: 12),
                          if (imageUrl.isNotEmpty)
                            Container(
                              height: 160,
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image: NetworkImage(imageUrl),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          Text(
                            description,
                            style: GoogleFonts.poppins(fontSize: 15),
                          ),
                        ]
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _hexToColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return Colors.grey.shade100;
    }
  }

  IconData _iconFromName(String name) {
    const icons = {
      'favorite': Icons.favorite,
      'bolt': Icons.bolt,
      'eco': Icons.eco,
      'apple': Icons.apple,
      'star': Icons.star,
      'fitness_center': Icons.fitness_center,
      'wb_sunny': Icons.wb_sunny,
      'healing': Icons.healing,
      'restaurant': Icons.restaurant,
    };
    return icons[name] ?? Icons.lightbulb;
  }
}
