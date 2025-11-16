import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/carbs_record.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

class CarbsFormScreen extends StatefulWidget {
  final String userId;

  const CarbsFormScreen({
    super.key,
    required this.userId,
  });

  @override
  State<CarbsFormScreen> createState() => _CarbsFormScreenState();
}

class _CarbsFormScreenState extends State<CarbsFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _carbsController = TextEditingController();
  final _glucoseController = TextEditingController();
  final _insulinController = TextEditingController();
  bool _isLoading = false;
  double _hyperglycemiaLimit = 180.0;
  double _targetGlucose = 100.0;
  double _correctionFactor = 0.0;
  bool _isHyperglycemic = false;

  @override
  void initState() {
    super.initState();
    _loadUserSettings();
  }

  Future<void> _loadUserSettings() async {
    setState(() => _isLoading = true);
    try {
      final userData = await FirestoreService().getUserInfo(widget.userId);
      if (userData != null) {
        print('Datos cargados del usuario:');
        print('Límite hiperglucemia: ${userData['hyperglycemiaLimit']}');
        print('Glucosa objetivo: ${userData['targetGlucose']}');
        print('Dosis diaria: ${userData['dailyDose']}');
        print('Sensible a insulina: ${userData['isSensitiveToInsulin']}');

        setState(() {
          _hyperglycemiaLimit = (userData['hyperglycemiaLimit'] ?? 180.0).toDouble();
          _targetGlucose = (userData['targetGlucose'] ?? 100.0).toDouble();
          final dailyDose = (userData['dailyDose'] ?? 0.0).toDouble();
          final isSensitiveToInsulin = userData['isSensitiveToInsulin'] ?? true;
          
          if (dailyDose > 0) {
            _correctionFactor = isSensitiveToInsulin ? 1700 / dailyDose : 1800 / dailyDose;
            print('Factor de corrección calculado: $_correctionFactor');
          } else {
            print('Error: Dosis diaria no configurada');
          }
        });
      }
    } catch (e) {
      print('Error al cargar configuración: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar configuración: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _calculateInsulin() {
    if (_glucoseController.text.isEmpty || _carbsController.text.isEmpty) return;

    final currentGlucose = double.parse(_glucoseController.text);
    final carbs = double.parse(_carbsController.text);

    print('\nCalculando dosis de insulina:');
    print('Glucosa actual: $currentGlucose');
    print('Límite hiperglucemia: $_hyperglycemiaLimit');
    print('Glucosa objetivo: $_targetGlucose');
    print('Factor de corrección: $_correctionFactor');

    // Validar si está en hiperglucemia
    if (currentGlucose >= _hyperglycemiaLimit) {
      print('¡ALERTA! Glucosa por encima del límite de hiperglucemia');
      
      if (_correctionFactor > 0) {
        // Calcular dosis correctiva
        final correctionDose = (currentGlucose - _targetGlucose) / _correctionFactor;
        print('Calculando dosis correctiva:');
        print('($currentGlucose - $_targetGlucose) / $_correctionFactor = $correctionDose');
        
        setState(() {
          _isHyperglycemic = true;
          _insulinController.text = correctionDose.toStringAsFixed(2);
        });

        // Mostrar mensaje de advertencia
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Tu nivel de glucosa (${currentGlucose.toStringAsFixed(0)} mg/dL) está por encima del límite '
                '(${_hyperglycemiaLimit.toStringAsFixed(0)} mg/dL). Se ignorarán los carbohidratos y se calculará '
                'una dosis correctiva usando el factor de corrección.',
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 7),
            ),
          );
        }
      } else {
        print('Error: No se puede calcular dosis correctiva, factor de corrección no disponible');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se puede calcular la dosis correctiva porque el factor de corrección no está configurado. '
              'Por favor, configure su dosis diaria total en la pantalla de cuenta.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 7),
          ),
        );
      }
    } else {
      print('Glucosa dentro del rango normal, calculando dosis por carbohidratos');
      // Calcular dosis normal por carbohidratos
      final insulinDose = carbs / 15;
      print('Dosis calculada por carbohidratos: $carbs / 15 = $insulinDose');
      
      setState(() {
        _isHyperglycemic = false;
        _insulinController.text = insulinDose.toStringAsFixed(2);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Registrar Carbohidratos',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: AppColors.primaryColor,
        elevation: 0,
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
                              'Información de la Comida',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _carbsController,
                              decoration: InputDecoration(
                                labelText: 'Carbohidratos (g)',
                                prefixIcon: const Icon(Icons.restaurant),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese los carbohidratos';
                                }
                                final num = double.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Por favor ingrese un valor válido';
                                }
                                return null;
                              },
                              onChanged: (_) => _calculateInsulin(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _glucoseController,
                              decoration: InputDecoration(
                                labelText: 'Glucosa Actual (mg/dL)',
                                prefixIcon: const Icon(Icons.water_drop),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingrese la glucosa';
                                }
                                final num = double.tryParse(value);
                                if (num == null || num <= 0) {
                                  return 'Por favor ingrese un valor válido';
                                }
                                return null;
                              },
                              onChanged: (_) => _calculateInsulin(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _insulinController,
                              decoration: InputDecoration(
                                labelText: 'Dosis de Insulina (unidades)',
                                prefixIcon: const Icon(Icons.medication),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              readOnly: true,
                            ),
                            if (_isHyperglycemic) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.orange),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Nivel de glucosa elevado. Se calculó la dosis correctiva usando el factor de corrección.',
                                        style: GoogleFonts.poppins(
                                          color: Colors.orange[800],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saveRecord,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          'Guardar Registro',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final record = CarbsRecord(
        carbs: double.parse(_carbsController.text),
        glucoseLevel: double.parse(_glucoseController.text),
        insulinDose: double.parse(_insulinController.text),
        dateTime: DateTime.now(),
      );

      await FirestoreService().addCarbsRecord(record, widget.userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registro guardado correctamente')),
        );
        Navigator.pop(context);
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
} 