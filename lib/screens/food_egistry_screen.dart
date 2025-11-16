import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';

class FoodRegistryScreen extends StatefulWidget {
  const FoodRegistryScreen({super.key});

  @override
  State<FoodRegistryScreen> createState() => _FoodRegistryScreenState();
}

class _FoodRegistryScreenState extends State<FoodRegistryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _carbsController = TextEditingController();

  Future<void> _saveFood() async {
    if (!_formKey.currentState!.validate()) return;
    await FirebaseFirestore.instance.collection('foods').add({
      'name': _nameController.text.trim(),
      'carbohydrates': double.parse(_carbsController.text.trim()),
      'createdAt': FieldValue.serverTimestamp(),
    });
    _nameController.clear();
    _carbsController.clear();
  }

  Future<void> _deleteFood(String id) async {
    await FirebaseFirestore.instance.collection('foods').doc(id).delete();
  }

  Future<void> _editFood(String id, String name, double carbs) async {
    _nameController.text = name;
    _carbsController.text = carbs.toString();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar alimento'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (value) => value == null || value.isEmpty ? 'Campo requerido' : null,
              ),
              TextFormField(
                controller: _carbsController,
                decoration: const InputDecoration(labelText: 'Carbohidratos (g)'),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || double.tryParse(value) == null ? 'Número inválido' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                await FirebaseFirestore.instance.collection('foods').doc(id).update({
                  'name': _nameController.text.trim(),
                  'carbohydrates': double.parse(_carbsController.text.trim()),
                });
                _nameController.clear();
                _carbsController.clear();
                Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _importCSV() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv']);
    if (result != null) {
      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      final lines = const LineSplitter().convert(content);
      for (var line in lines.skip(1)) {
        final parts = line.split(',');
        if (parts.length == 2) {
          final name = parts[0].trim();
          final carbs = double.tryParse(parts[1].trim()) ?? 0;
          await FirebaseFirestore.instance.collection('foods').add({
            'name': name,
            'carbohydrates': carbs,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Alimentos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Importar desde CSV',
            onPressed: _importCSV,
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Nombre del alimento'),
                    validator: (value) => value == null || value.isEmpty ? 'Campo requerido' : null,
                  ),
                  TextFormField(
                    controller: _carbsController,
                    decoration: const InputDecoration(labelText: 'Carbohidratos (g)'),
                    keyboardType: TextInputType.number,
                    validator: (value) => value == null || double.tryParse(value) == null ? 'Número inválido' : null,
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(onPressed: _saveFood, child: const Text('Guardar')),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('foods')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return ListTile(
                      title: Text(data['name'] ?? 'Sin nombre'),
                      subtitle: Text('${data['carbohydrates']} g'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _editFood(doc.id, data['name'], data['carbohydrates'] * 1.0),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => _deleteFood(doc.id),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
