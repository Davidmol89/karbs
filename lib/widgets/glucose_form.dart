import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/glucose_record.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

class GlucoseForm extends StatefulWidget {
  final String userId;

  const GlucoseForm({super.key, required this.userId});

  @override
  State<GlucoseForm> createState() => _GlucoseFormState();
}

class _GlucoseFormState extends State<GlucoseForm> {
  final _formKey = GlobalKey<FormState>();
  final _glucoseController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _glucoseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final glucoseValue = double.parse(_glucoseController.text.trim());
      final notes = _notesController.text.trim().isNotEmpty 
          ? _notesController.text.trim() 
          : null;

      await FirestoreService().addGlucoseRecord(
        GlucoseRecord(
          value: glucoseValue,
          dateTime: DateTime.now(),
          notes: notes,
        ),
        widget.userId,
      );

      _glucoseController.clear();
      _notesController.clear();

      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registro de glucosa guardado correctamente'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green,
        ),
      );

      setState(() {});
      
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

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registrar Glucosa',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textColor,
            ),
          ),
          const SizedBox(height: 20),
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
                labelText: 'Nivel de glucosa (mg/dL)',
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
              validator: _validateGlucose,
            ),
          ),
          const SizedBox(height: 16),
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
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'Notas (opcional)',
                labelStyle: GoogleFonts.poppins(),
                prefixIcon: const Icon(Icons.note, color: AppColors.primaryColor),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
              style: GoogleFonts.poppins(),
              maxLines: 2,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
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
                        const Icon(Icons.save, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Guardar Registro',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w500,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String? _validateGlucose(String? value) {
    if (value == null || value.isEmpty) return 'Ingrese un valor';
    final glucose = double.tryParse(value);
    if (glucose == null) return 'Número inválido';
    if (glucose <= 20) return 'Valor demasiado bajo';
    if (glucose > 600) return 'Valor demasiado alto';
    return null;
  }
}