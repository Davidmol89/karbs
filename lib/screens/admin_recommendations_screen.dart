import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

class AdminRecommendationsScreen extends StatefulWidget {
  final String? recommendationId;
  final Map<String, dynamic>? existingData;

  const AdminRecommendationsScreen({super.key, this.recommendationId, this.existingData});

  @override
  _AdminRecommendationsScreenState createState() => _AdminRecommendationsScreenState();
}

class _AdminRecommendationsScreenState extends State<AdminRecommendationsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();
  Color _selectedColor = Colors.lightBlue.shade100;
  String _selectedIconName = 'favorite';
  bool _isLoading = false;

  final List<String> iconOptions = [
    'favorite', 'bolt', 'eco', 'apple', 'star', 'fitness_center', 'wb_sunny', 'healing', 'restaurant'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      _titleController.text = widget.existingData!['title'] ?? '';
      _descriptionController.text = widget.existingData!['description'] ?? '';
      _imageUrlController.text = widget.existingData!['imageUrl'] ?? '';
      _selectedIconName = widget.existingData!['iconName'] ?? 'favorite';
      _selectedColor = _hexToColor(widget.existingData!['colorHex'] ?? '#E0F7FA');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _saveRecommendation() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) throw Exception('Usuario no autenticado');

        final data = {
          'title': _titleController.text,
          'description': _descriptionController.text,
          'colorHex': '#${_selectedColor.value.toRadixString(16).substring(2)}',
          'iconName': _selectedIconName,
          'imageUrl': _imageUrlController.text,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': user.uid,
        };

        if (widget.recommendationId != null) {
          await FirebaseFirestore.instance
              .collection('recommendations')
              .doc(widget.recommendationId)
              .update(data);
        } else {
          await FirebaseFirestore.instance.collection('recommendations').add(data);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Recomendación guardada'), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _deleteRecommendation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar Eliminación"),
        content: const Text("¿Estás seguro de que deseas eliminar esta recomendación?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Eliminar")),
        ],
      ),
    );

    if (confirm == true && widget.recommendationId != null) {
      await FirebaseFirestore.instance
          .collection('recommendations')
          .doc(widget.recommendationId)
          .delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recomendación eliminada'), backgroundColor: Colors.red),
        );
        Navigator.pop(context);
      }
    }
  }

  Widget _buildIconSelector() {
    return Wrap(
      spacing: 10,
      children: iconOptions.map((name) {
        final icon = _iconFromName(name);
        final selected = _selectedIconName == name;
        return GestureDetector(
          onTap: () => setState(() => _selectedIconName = name),
          child: CircleAvatar(
            backgroundColor: selected ? _selectedColor : Colors.grey.shade200,
            child: Icon(icon, color: selected ? Colors.white : Colors.black),
          ),
        );
      }).toList(),
    );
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

  void _openColorPicker() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Selecciona un color"),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: _selectedColor,
            onColorChanged: (color) => setState(() => _selectedColor = color),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cerrar"),
          ),
        ],
      ),
    );
  }

  Color _hexToColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return Colors.lightBlue.shade100;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recommendationId != null ? 'Editar Recomendación' : 'Agregar Recomendación'),
        actions: widget.recommendationId != null
            ? [
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: _deleteRecommendation,
                )
              ]
            : null,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Título'),
                  validator: (value) => value == null || value.isEmpty ? 'Ingresa un título' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                  validator: (value) => value == null || value.isEmpty ? 'Ingresa una descripción' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageUrlController,
                  decoration: const InputDecoration(labelText: 'URL de Imagen'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text("Color: "),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _openColorPicker,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _selectedColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text("Ícono:"),
                const SizedBox(height: 8),
                _buildIconSelector(),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveRecommendation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedColor,
                      foregroundColor: Colors.white,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}