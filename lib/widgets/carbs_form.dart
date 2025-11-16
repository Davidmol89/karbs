import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/carbs_record.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/calculations.dart';

class CarbsForm extends StatefulWidget {
  final String userId;

  const CarbsForm({super.key, required this.userId});

  @override
  State<CarbsForm> createState() => _CarbsFormState();
}

class SelectedFood {
  final String id;
  final String name;
  final double carbs;
  final bool isCustom;

  SelectedFood({
    required this.id,
    required this.name,
    required this.carbs,
    this.isCustom = false,
  });
}

class _CarbsFormState extends State<CarbsForm> {
  final _formKey = GlobalKey<FormState>();
  final _glucoseController = TextEditingController();
  final _glucoseobjController = TextEditingController();
  final _customCarbsController = TextEditingController();
  final _searchController = TextEditingController();
  
  List<SelectedFood> _selectedFoods = [];
  double _totalCarbs = 0.0;
  double _insulinDose = 0.0;
  bool _isLoading = false;
  bool _showResult = false;
  bool _showFoodSelector = false;
  bool _showCustomInput = false;
  String _searchQuery = '';
  
  double _hypoglycemiaLimit = 70.0;
  double _hyperglycemiaLimit = 180.0;
  double _targetGlucose = 100.0;
  double _correctionFactor = 50.0;
  double _insulinRatio = 15.0;
  double? _correctiveDose;
  bool _isHypoglycemic = false;

  @override
  void initState() {
    super.initState();
    _loadUserSettings();
  }

  Future<void> _loadUserSettings() async {
    try {
      final userData = await FirestoreService().getUserInfo(widget.userId);
      if (userData != null) {
        setState(() {
          _hypoglycemiaLimit = (userData['hypoglycemiaLimit'] ?? 70.0).toDouble();
          _hyperglycemiaLimit = (userData['hyperglycemiaLimit'] ?? 180.0).toDouble();
          _targetGlucose = (100.0).toDouble();
          _correctionFactor = (userData['correctionFactor'] ?? 50.0).toDouble();
          _insulinRatio = (userData['insulinRatio'] ?? 15.0).toDouble();
        });
      }
    } catch (e) {
      print('Error al cargar configuración: $e');
    }
  }

  @override
  void dispose() {
    _glucoseController.dispose();
    _glucoseobjController.dispose();
    _customCarbsController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _addSelectedFood(String id, String name, double carbs, {bool isCustom = false}) {
    setState(() {
      _selectedFoods.add(SelectedFood(
        id: id,
        name: name,
        carbs: carbs,
        isCustom: isCustom,
      ));
      _updateTotalCarbs();
    });
  }

  void _removeSelectedFood(int index) {
    setState(() {
      _selectedFoods.removeAt(index);
      _updateTotalCarbs();
    });
  }

  void _updateTotalCarbs() {
    _totalCarbs = _selectedFoods.fold(0.0, (sum, food) => sum + food.carbs);
  }

  void _addCustomCarbs() {
    if (_customCarbsController.text.trim().isEmpty) return;
    
    final carbs = double.tryParse(_customCarbsController.text.trim());
    if (carbs == null || carbs <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingrese un valor válido de carbohidratos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _addSelectedFood(
      DateTime.now().millisecondsSinceEpoch.toString(),
      'Carbohidratos personalizados',
      carbs,
      isCustom: true,
    );
    
    _customCarbsController.clear();
    setState(() {
      _showCustomInput = false;
    });
  }

  Future<void> _showTargetGlucoseDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Glucosa Objetiva'),
          content: TextFormField(
            controller: _glucoseobjController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Ingrese la glucosa objetivo (mg/dL)',
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: const Text('Aceptar'),
              onPressed: () {
                if (_glucoseobjController.text.trim().isNotEmpty) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveResult() async {
    if (_insulinDose <= 0 || !_showResult) return;

    try {
      final glucosaActual = double.parse(_glucoseController.text.trim());

      await FirestoreService().addCarbsRecord(
        CarbsRecord(
          carbs: _totalCarbs,
          glucoseLevel: glucosaActual,
          insulinDose: _insulinDose,
          dateTime: DateTime.now(),
        ),
        widget.userId,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registro guardado exitosamente'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _calculateInsulin() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_totalCarbs <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe seleccionar al menos un alimento o agregar carbohidratos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _showResult = false;
      _correctiveDose = null;
      _isHypoglycemic = false;
    });

    try {
      final glucosaActual = double.parse(_glucoseController.text.trim());

      if (glucosaActual < _hypoglycemiaLimit) {
        setState(() {
          _isHypoglycemic = true;
          _showResult = true;
          _isLoading = false;
          _insulinDose = 0.0;
        });
        return;
      }

      const dosisMaximaFija = 10.0;

      if (glucosaActual > _hyperglycemiaLimit) {
        await _showTargetGlucoseDialog();
        final glObjetiva = double.tryParse(_glucoseobjController.text.trim()) ?? _targetGlucose;

        _correctiveDose = (glucosaActual - glObjetiva) / _correctionFactor;

        setState(() {
          _insulinDose = _correctiveDose!;
          _showResult = true;
          _isLoading = false;
        });

        return;
      }

      final dosis = calculateInsulinDose(
        carbs: _totalCarbs,
        currentGlucose: glucosaActual,
        insulinRatio: _insulinRatio,
        correctionFactor: _correctionFactor,
        GlucoseObjective: _targetGlucose,
        maxDose: dosisMaximaFija,
      );

      setState(() {
        _insulinDose = dosis;
        _showResult = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _glucoseController.clear();
    _searchController.clear();
    _customCarbsController.clear();
    setState(() {
      _selectedFoods.clear();
      _totalCarbs = 0.0;
      _insulinDose = 0.0;
      _showResult = false;
      _showFoodSelector = false;
      _showCustomInput = false;
      _searchQuery = '';
    });
  }

  Widget _buildFoodSelector() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar alimento...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          Container(
            height: 200,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('foods')
                  .orderBy('name')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final foods = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  return _searchQuery.isEmpty || name.contains(_searchQuery);
                }).toList();

                if (foods.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'No se encontraron alimentos',
                          style: GoogleFonts.poppins(color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _showCustomInput = true;
                            });
                          },
                          child: Text(
                            'Agregar carbohidratos manualmente',
                            style: GoogleFonts.poppins(color: AppColors.primaryColor),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: foods.length,
                  itemBuilder: (context, index) {
                    final doc = foods[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final name = data['name'] ?? 'Sin nombre';
                    final carbs = (data['carbohydrates'] ?? 0.0).toDouble();

                    return ListTile(
                      title: Text(name),
                      subtitle: Text('${carbs.toStringAsFixed(1)} g de carbohidratos'),
                      trailing: IconButton(
                        icon: const Icon(Icons.add_circle, color: AppColors.primaryColor),
                        onPressed: () {
                          _addSelectedFood(doc.id, name, carbs);
                        },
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

  Widget _buildSelectedFoods() {
    if (_selectedFoods.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Alimentos:',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Total: ${_totalCarbs.toStringAsFixed(1)} g',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(_selectedFoods.length, (index) {
              final food = _selectedFoods[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              food.isCustom ? Icons.edit : Icons.fastfood,
                              size: 16,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                food.name,
                                style: GoogleFonts.poppins(fontSize: 14),
                              ),
                            ),
                            Text(
                              '${food.carbs.toStringAsFixed(1)} g',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.remove_circle, color: Colors.red),
                      onPressed: () => _removeSelectedFood(index),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomCarbsInput() {
    if (!_showCustomInput) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Agregar carbohidratos manualmente',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customCarbsController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Gramos de carbohidratos',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addCustomCarbs,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Agregar'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() {
                  _showCustomInput = false;
                  _customCarbsController.clear();
                });
              },
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registrar Carbohidratos',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textColor,
            ),
          ),
          const SizedBox(height: 20),
          
          // Botones para seleccionar alimentos
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _showFoodSelector = !_showFoodSelector;
                      _showCustomInput = false;
                    });
                  },
                  icon: const Icon(Icons.restaurant_menu),
                  label: const Text('Seleccionar Alimentos'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _showFoodSelector ? AppColors.primaryColor : Colors.grey[200],
                    foregroundColor: _showFoodSelector ? Colors.white : Colors.black54,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _showCustomInput = !_showCustomInput;
                    _showFoodSelector = false;
                  });
                },
                icon: const Icon(Icons.edit),
                label: const Text('Manual'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _showCustomInput ? AppColors.primaryColor : Colors.grey[200],
                  foregroundColor: _showCustomInput ? Colors.white : Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Selector de alimentos
          if (_showFoodSelector) ...[
            _buildFoodSelector(),
            const SizedBox(height: 16),
          ],

          // Input manual de carbohidratos
          if (_showCustomInput) ...[
            _buildCustomCarbsInput(),
            const SizedBox(height: 16),
          ],

          // Alimentos seleccionados
          _buildSelectedFoods(),
          if (_selectedFoods.isNotEmpty) const SizedBox(height: 16),

          // Campo de glucometría
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: TextFormField(
              controller: _glucoseController,
              decoration: InputDecoration(
                labelText: 'Glucometria',
                labelStyle: GoogleFonts.poppins(),
                prefixIcon: const Icon(Icons.water_drop, color: AppColors.primaryColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
              style: GoogleFonts.poppins(),
              keyboardType: TextInputType.number,
              validator: _validateGlucoseLevel,
            ),
          ),
          const SizedBox(height: 24),

          // Botones de acción
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _calculateInsulin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 4,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.calculate, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Calcular Dosis',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: _clearForm,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    'Limpiar',
                    style: GoogleFonts.poppins(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Botón guardar
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Guardar Resultado'),
              onPressed: _saveResult,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          // Resultados
          if (_showResult) ...[
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_isHypoglycemic) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.red[700], size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '¡Nivel de glucosa muy bajo!',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'No es recomendable aplicarse insulina en este momento. Consume carbohidratos de acción rápida.',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red[700],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Icon(Icons.insights, color: AppColors.primaryColor, size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dosis recomendada',
                                style: GoogleFonts.poppins(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${_insulinDose.toStringAsFixed(2)} unidades',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                  color: AppColors.textColor,
                                ),
                              ),
                              if (_totalCarbs > 0)
                                Text(
                                  'Total carbohidratos: ${_totalCarbs.toStringAsFixed(1)} g',
                                  style: GoogleFonts.poppins(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_correctiveDose != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.red[700], size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '¡Nivel de glucosa elevado!',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Dosis correctiva recomendada: ${_correctiveDose!.toStringAsFixed(2)} unidades. El factor de corrección está diseñado para corregir los niveles de glucosa en sangre cuando están por encima de los rangos objetivo.',
                                    style: GoogleFonts.poppins(
                                      color: Colors.red[700],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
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
          ],
        ],
      ),
    );
  }

  String? _validateGlucoseLevel(String? value) {
    if (value == null || value.isEmpty) return 'Campo requerido';
    final numValue = double.tryParse(value);
    if (numValue == null) return 'Número inválido';
    if (numValue < 0) return 'No puede ser negativo';
    if (numValue > 600) return 'Valor demasiado alto';
    return null;
  }
}