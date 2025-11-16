import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  _AccountScreenState createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _countryController = TextEditingController();
  final _hypoglycemiaController = TextEditingController();
  final _hyperglycemiaController = TextEditingController();
  final _insulinRatio = TextEditingController();
  final _dailyDoseController = TextEditingController();
  bool _isEditing = false;
  bool _isSensitiveToInsulin = true;
  double _correctionFactor = 0.0;
  String? _gender;
  bool? _usesInsulin;
  DateTime? _birthDate;
  bool _isLoading = false;
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _lastNameController.dispose();
    _countryController.dispose();
    _hypoglycemiaController.dispose();
    _hyperglycemiaController.dispose();
    _insulinRatio.dispose();
    _dailyDoseController.dispose();
    
    super.dispose();
  }

  Future<void> _loadUserData() async {
    if (_currentUser == null) return;

    setState(() => _isLoading = true);
    try {
      final userData = await FirestoreService().getUserInfo(_currentUser!.uid);
      if (userData != null) {
        setState(() {
          _nameController.text = userData['name'] ?? '';
          _lastNameController.text = userData['lastName'] ?? '';
          _countryController.text = userData['country'] ?? '';
          _emailController.text = userData['email'] ?? '';
          _phoneController.text = userData['phone'] ?? '';
          _hypoglycemiaController.text = (userData['hypoglycemiaLimit'] ?? 70.0).toString();
          _hyperglycemiaController.text = (userData['hyperglycemiaLimit'] ?? 180.0).toString();
          _insulinRatio.text = (userData['insulinRatio'] ?? 15.0).toString();
          _dailyDoseController.text = (userData['dailyDose'] ?? '').toString();
          _isSensitiveToInsulin = userData['isSensitiveToInsulin'] ?? true;
          _gender = userData['gender'];
          _usesInsulin = userData['usesInsulin'];
          _birthDate = userData['birthDate'] != null ? (userData['birthDate'] as Timestamp).toDate() : null;

          if (_dailyDoseController.text.isNotEmpty) {
            final dailyDose = double.parse(_dailyDoseController.text);
            _correctionFactor = _isSensitiveToInsulin ? 1700 / dailyDose : 1800 / dailyDose;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar datos: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveUserData() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final dailyDose = double.parse(_dailyDoseController.text);
      _correctionFactor = _isSensitiveToInsulin ? 1700 / dailyDose : 1800 / dailyDose;

      await FirestoreService().updateUserSettings(
        _currentUser!.uid,
        name: _nameController.text,
        lastName: _lastNameController.text,
        country: _countryController.text,
        phone: _phoneController.text, // Agregado phone
        hypoglycemiaLimit: double.parse(_hypoglycemiaController.text),
        hyperglycemiaLimit: double.parse(_hyperglycemiaController.text),
        insulinRatio: double.parse(_insulinRatio.text),
        dailyDose: dailyDose,
        isSensitiveToInsulin: _isSensitiveToInsulin,
        correctionFactor: _correctionFactor,
        gender: _gender,
        usesInsulin: _usesInsulin,
        birthDate: _birthDate != null ? Timestamp.fromDate(_birthDate!) : null,
      );

      setState(() => _isEditing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Configuración guardada correctamente')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildCountryField() {
    return TextFormField(
      controller: _countryController,
      decoration: InputDecoration(
        labelText: 'País de residencia',
        prefixIcon: const Icon(Icons.flag),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
      enabled: _isEditing,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Por favor ingrese su país';
        }
        return null;
      },
    );
  }

  Widget _buildLastNameField() {
    return TextFormField(
      controller: _lastNameController,
      decoration: InputDecoration(
        labelText: 'Apellido',
        prefixIcon: const Icon(Icons.person_outline),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
      enabled: _isEditing,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Por favor ingrese su apellido';
        }
        return null;
      },
    );
  }

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      value: _gender,
      decoration: InputDecoration(
        labelText: 'Género',
        prefixIcon: const Icon(Icons.transgender),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
      items: const [
        DropdownMenuItem(value: 'Masculino', child: Text('Masculino')),
        DropdownMenuItem(value: 'Femenino', child: Text('Femenino')),
        DropdownMenuItem(value: 'Otro', child: Text('Otro')),
      ],
      onChanged: _isEditing ? (value) => setState(() => _gender = value) : null,
    );
  }

  Widget _buildInsulinSwitch() {
    return SwitchListTile(
      title: const Text('¿Usas insulina?'),
      value: _usesInsulin ?? false,
      onChanged: _isEditing ? (value) => setState(() => _usesInsulin = value) : null,
    );
  }

  Widget _buildBirthDatePicker() {
    return InkWell(
      onTap: _isEditing
          ? () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _birthDate ?? DateTime(2005),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => _birthDate = picked);
            }
          : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Fecha de nacimiento',
          prefixIcon: const Icon(Icons.cake),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: Text(
          _birthDate != null ? DateFormat('dd/MM/yyyy').format(_birthDate!) : 'Seleccionar fecha',
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: _birthDate != null ? Colors.black87 : Colors.grey,
          ),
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
        title: Text(
          'Mi Cuenta',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: AppColors.primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () {
              if (_isEditing) {
                // Si está cancelando, recargar los datos originales
                _loadUserData();
              }
              setState(() {
                _isEditing = !_isEditing;
              });
            },
            tooltip: _isEditing ? 'Cancelar' : 'Editar',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Información Personal',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _nameController,
                              decoration: InputDecoration(
                                labelText: 'Nombre',
                                prefixIcon: const Icon(Icons.person),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: _isEditing,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese su nombre';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            _buildLastNameField(),
                            const SizedBox(height: 16),
                            _buildCountryField(),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              decoration: InputDecoration(
                                labelText: 'Correo Electrónico',
                                prefixIcon: const Icon(Icons.email),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: false,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _phoneController,
                              decoration: InputDecoration(
                                labelText: 'Teléfono',
                                prefixIcon: const Icon(Icons.phone),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: _isEditing,
                            ),
                            const SizedBox(height: 16),
                            _buildGenderDropdown(),
                            const SizedBox(height: 16),
                            _buildInsulinSwitch(),
                            const SizedBox(height: 16),
                            _buildBirthDatePicker(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ajustes de Glucosa',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _hypoglycemiaController,
                              decoration: InputDecoration(
                                labelText: 'Límite de Hipoglucemia (mg/dL)',
                                prefixIcon: const Icon(Icons.water_drop),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: _isEditing,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese un valor';
                                }
                                final num = double.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Por favor ingrese un valor válido';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _hyperglycemiaController,
                              decoration: InputDecoration(
                                labelText: 'Límite de Hiperglucemia (mg/dL)',
                                prefixIcon: const Icon(Icons.water_drop),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: _isEditing,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese un valor';
                                }
                                final num = double.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Por favor ingrese un valor válido';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _insulinRatio,
                              decoration: InputDecoration(
                                labelText: 'Ratio insulina',
                                prefixIcon: const Icon(Icons.water_drop),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: _isEditing,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese un valor';
                                }
                                final num = double.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Por favor ingrese un valor válido';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ajustes de Insulina',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _dailyDoseController,
                              decoration: InputDecoration(
                                labelText: 'Dosis Total Diaria de Insulina',
                                prefixIcon: const Icon(Icons.medication),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              enabled: _isEditing,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese la dosis diaria';
                                }
                                final num = double.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Por favor ingrese un valor válido';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Sensibilidad a la Insulina',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    RadioListTile<bool>(
                                      title: const Text('Sensible (1700)'),
                                      value: true,
                                      groupValue: _isSensitiveToInsulin,
                                      onChanged: _isEditing ? (value) {
                                        setState(() {
                                          _isSensitiveToInsulin = value!;
                                          if (_dailyDoseController.text.isNotEmpty) {
                                            final dailyDose = double.parse(_dailyDoseController.text);
                                            _correctionFactor = 1700 / dailyDose;
                                          }
                                        });
                                      } : null,
                                    ),
                                    RadioListTile<bool>(
                                      title: const Text('No Sensible (1800)'),
                                      value: false,
                                      groupValue: _isSensitiveToInsulin,
                                      onChanged: _isEditing ? (value) {
                                        setState(() {
                                          _isSensitiveToInsulin = value!;
                                          if (_dailyDoseController.text.isNotEmpty) {
                                            final dailyDose = double.parse(_dailyDoseController.text);
                                            _correctionFactor = 1800 / dailyDose;
                                          }
                                        });
                                      } : null,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_correctionFactor > 0) ...[
                              const SizedBox(height: 16),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Factor de Corrección',
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${_correctionFactor.toStringAsFixed(1)} mg/dL por unidad',
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          color: AppColors.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _saveUserData,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            'Guardar Cambios',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}