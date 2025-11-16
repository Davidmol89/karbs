import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _pageController = PageController();
  final _formKey = GlobalKey<FormState>();
  String? _birthDateError;

  final _nameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _countryController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  DateTime? _birthDate;

  // Funciones para obtener el valor actual o predeterminado
  int? get currentBirthYear => _birthDate?.year;
  int? get currentBirthMonth => _birthDate?.month;
  int? get currentBirthDay => _birthDate?.day;

  bool _acceptedTerms = false;
  bool _acceptedPrivacy = false;
  bool _acceptedkarbs2 = false;
  bool _isLoading = false;

  Future<void> _register() async {
    if (_birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona tu fecha de nacimiento')),
      );
      return;
    }

    // Validación de edad mínima y máxima
    final today = DateTime.now();
    final age =
        today.year -
        _birthDate!.year -
        ((today.month < _birthDate!.month ||
                (today.month == _birthDate!.month &&
                    today.day < _birthDate!.day))
            ? 1
            : 0);

    if (age < 5 || age > 80) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La edad debe estar entre 5 y 80 años')),
      );
      return;
    }

    if (!_acceptedTerms || !_acceptedPrivacy || !_acceptedkarbs2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes aceptar todos los consentimientos obligatorios'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      final user = credential.user;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener el usuario.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      await credential.user?.sendEmailVerification();

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': _emailController.text.trim(),
        'name': _nameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'country': _countryController.text.trim(),
        'birthDate': Timestamp.fromDate(_birthDate!),
        'consentTerms': _acceptedTerms,
        'consentPrivacy': _acceptedPrivacy,
        'consentkarbs2': _acceptedkarbs2,
        'isEmailVerified': false,
        'firstLogin': true,
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registro exitoso. Revisa tu correo.')),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Error de registro'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error inesperado: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _nextPage() {
    final formValid = _formKey.currentState!.validate();

    if (_birthDate == null) {
      setState(() => _birthDateError = 'Selecciona una fecha válida');
      return;
    }

    final today = DateTime.now();
    final age =
        today.year -
        _birthDate!.year -
        ((today.month < _birthDate!.month ||
                (today.month == _birthDate!.month &&
                    today.day < _birthDate!.day))
            ? 1
            : 0);

    if (age < 5 || age > 80) {
      setState(() => _birthDateError = 'La edad debe estar entre 5 y 80 años');
      return;
    }

    setState(() => _birthDateError = null); // Limpiar errores si todo está bien

    if (formValid) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registro')),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [_buildFormPage(), _buildConsentPage()],
      ),
    );
  }

  Widget _buildFormPage() {
    // Colores de la aplicación para mantener consistencia
    final Color primaryColor = Colors.blue;
    final Color labelColor = const Color(0xFF2D3748);
    final Color hintColor = Colors.grey.shade500;
    final Color fieldBorderColor = Colors.grey.shade300;

    // Radio de borde para campos
    final double borderRadius = 12.0;

    // Función para crear un campo de texto estándar
    Widget _buildTextField({
      required String label,
      required TextEditingController controller,
      bool isRequired = true,
      TextInputType keyboardType = TextInputType.text,
      String? hintText,
      String? Function(String?)? validator,
      Widget? suffix,
      bool obscureText = false,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
              children: [
                TextSpan(text: label),
                if (isRequired)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              obscureText: obscureText,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(color: hintColor, fontSize: 15),
                filled: true,
                fillColor: Colors.white,
                suffixIcon: suffix,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(color: fieldBorderColor, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(color: fieldBorderColor, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(color: primaryColor, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: const BorderSide(color: Colors.red, width: 1),
                ),
              ),
              validator:
                  validator ??
                  ((value) =>
                      (isRequired && (value == null || value.isEmpty))
                          ? 'Este campo es obligatorio'
                          : null),
            ),
          ),
        ],
      );
    }

    // Función para crear un campo de selección
    Widget _buildDropdownField({
      required String label,
      required String? value,
      required List<DropdownMenuItem<String>> items,
      required Function(String?) onChanged,
      bool isRequired = true,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
              children: [
                TextSpan(text: label),
                if (isRequired)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: DropdownButtonFormField<String>(
              value: value,
              items: items,
              onChanged: onChanged,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(color: fieldBorderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(color: fieldBorderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(color: primaryColor, width: 1.5),
                ),
              ),
              icon: Icon(Icons.keyboard_arrow_down, color: primaryColor),
              isExpanded: true,
              validator:
                  (value) =>
                      (isRequired && (value == null || value.isEmpty))
                          ? 'Este campo es obligatorio'
                          : null,
              dropdownColor: Colors.white,
            ),
          ),
        ],
      );
    }

    // Lista de países para el dropdown
    final countries = [
      const DropdownMenuItem(value: 'Colombia', child: Text('Colombia')),
      const DropdownMenuItem(value: 'México', child: Text('México')),
      const DropdownMenuItem(value: 'Argentina', child: Text('Argentina')),
      const DropdownMenuItem(value: 'España', child: Text('España')),
      const DropdownMenuItem(value: 'Chile', child: Text('Chile')),
      const DropdownMenuItem(value: 'Perú', child: Text('Perú')),
      const DropdownMenuItem(value: 'Ecuador', child: Text('Ecuador')),
      const DropdownMenuItem(value: 'Venezuela', child: Text('Venezuela')),
      const DropdownMenuItem(value: 'Bolivia', child: Text('Bolivia')),
      const DropdownMenuItem(value: 'Paraguay', child: Text('Paraguay')),
      const DropdownMenuItem(value: 'Uruguay', child: Text('Uruguay')),
    ];

    // Configuración fecha de nacimiento
    final int currentYear = DateTime.now().year;
    final List<int> years = List.generate(100, (index) => currentYear - index);
    final List<int> months = List.generate(12, (index) => index + 1);
    final List<int> days = List.generate(31, (index) => index + 1);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: true,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Decorative lines and header
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 4,
                              color: Colors.blue.shade800,
                            ),
                            Container(
                              width: 60,
                              height: 4,
                              color: Colors.blue.shade600,
                            ),
                            Container(
                              width: 60,
                              height: 4,
                              color: Colors.blue.shade400,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Crea tu cuenta',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: labelColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Complete la siguiente información para crear su cuenta.',
                          style: TextStyle(
                            fontSize: 15,
                            color: labelColor.withOpacity(0.8),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Nombre
                        _buildTextField(
                          label: 'Nombre',
                          controller: _nameController,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingrese su nombre';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Apellido
                        _buildTextField(
                          label: 'Apellido',
                          controller: _lastNameController,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingrese su apellido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Correo electrónico
                        _buildTextField(
                          label: 'Correo electrónico',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingrese su correo electrónico';
                            }
                            if (!value.contains('@') || !value.contains('.')) {
                              return 'Por favor ingrese un correo electrónico válido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        // Tip de correo electrónico
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(
                              borderRadius - 4,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: primaryColor,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Utilice un correo electrónico al que siempre tendrá acceso para cambios futuros.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Contraseña
                        _buildTextField(
                          label: 'Contraseña',
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed:
                                () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty)
                              return 'Ingresa una contraseña';
                            if (value.length < 8) return 'Mínimo 8 caracteres';
                            if (!value.contains(RegExp(r'[A-Z]')))
                              return 'Debe incluir una mayúscula';
                            if (!value.contains(RegExp(r'[0-9]')))
                              return 'Debe incluir un número';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Confirmar contraseña
                        _buildTextField(
                          label: 'Confirmar contraseña',
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          suffix: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed:
                                () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty)
                              return 'Confirma tu contraseña';
                            if (value != _passwordController.text)
                              return 'Las contraseñas no coinciden';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Fecha de nacimiento
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: labelColor,
                                ),
                                children: const [
                                  TextSpan(text: 'Fecha de nacimiento'),
                                  TextSpan(
                                    text: ' *',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Fecha de nacimiento en tres campos
                            Row(
                              children: [
                                // Año
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: labelColor.withOpacity(0.7),
                                          ),
                                          children: const [
                                            TextSpan(text: 'Año'),
                                            TextSpan(
                                              text: ' *',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            borderRadius,
                                          ),
                                          color: Colors.white,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.03,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: DropdownButtonFormField<int>(
                                          value: currentBirthYear,
                                          decoration: InputDecoration(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              borderSide: BorderSide(
                                                color: fieldBorderColor,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              borderSide: BorderSide(
                                                color: fieldBorderColor,
                                              ),
                                            ),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          items:
                                              years
                                                  .map(
                                                    (year) => DropdownMenuItem(
                                                      value: year,
                                                      child: Text(
                                                        year.toString(),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                          onChanged: (year) {
                                            if (year != null) {
                                              setState(() {
                                                _birthDate = DateTime(
                                                  year,
                                                  _birthDate?.month ?? 1,
                                                  _birthDate?.day ?? 1,
                                                );
                                              });
                                            }
                                          },
                                          icon: Icon(
                                            Icons.keyboard_arrow_down,
                                            color: primaryColor,
                                          ),
                                          validator:
                                              (_) =>
                                                  _birthDate == null
                                                      ? 'Requerido'
                                                      : null,
                                          isExpanded: true,
                                          dropdownColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Mes
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: labelColor.withOpacity(0.7),
                                          ),
                                          children: const [
                                            TextSpan(text: 'Mes'),
                                            TextSpan(
                                              text: ' *',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            borderRadius,
                                          ),
                                          color: Colors.white,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.03,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: DropdownButtonFormField<int>(
                                          value: currentBirthMonth,
                                          decoration: InputDecoration(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              borderSide: BorderSide(
                                                color: fieldBorderColor,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              borderSide: BorderSide(
                                                color: fieldBorderColor,
                                              ),
                                            ),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          items:
                                              months
                                                  .map(
                                                    (month) => DropdownMenuItem(
                                                      value: month,
                                                      child: Text(
                                                        _getMonthName(month),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                          onChanged: (month) {
                                            if (month != null) {
                                              setState(() {
                                                _birthDate = DateTime(
                                                  _birthDate?.year ??
                                                      currentYear - 18,
                                                  month,
                                                  _birthDate?.day ?? 1,
                                                );
                                              });
                                            }
                                          },
                                          icon: Icon(
                                            Icons.keyboard_arrow_down,
                                            color: primaryColor,
                                          ),
                                          validator:
                                              (_) =>
                                                  _birthDate == null
                                                      ? 'Requerido'
                                                      : null,
                                          isExpanded: true,
                                          dropdownColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Día
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: labelColor.withOpacity(0.7),
                                          ),
                                          children: const [
                                            TextSpan(text: 'Día'),
                                            TextSpan(
                                              text: ' *',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            borderRadius,
                                          ),
                                          color: Colors.white,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.03,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: DropdownButtonFormField<int>(
                                          value: currentBirthDay,
                                          decoration: InputDecoration(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              borderSide: BorderSide(
                                                color: fieldBorderColor,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              borderSide: BorderSide(
                                                color: fieldBorderColor,
                                              ),
                                            ),
                                            filled: true,
                                            fillColor: Colors.white,
                                          ),
                                          items:
                                              days
                                                  .map(
                                                    (day) => DropdownMenuItem(
                                                      value: day,
                                                      child: Text(
                                                        day.toString(),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                          onChanged: (day) {
                                            if (day != null) {
                                              setState(() {
                                                _birthDate = DateTime(
                                                  _birthDate?.year ??
                                                      currentYear - 18,
                                                  _birthDate?.month ?? 1,
                                                  day,
                                                );
                                              });
                                            }
                                          },
                                          icon: Icon(
                                            Icons.keyboard_arrow_down,
                                            color: primaryColor,
                                          ),
                                          validator:
                                              (_) =>
                                                  _birthDate == null
                                                      ? 'Requerido'
                                                      : null,
                                          isExpanded: true,
                                          dropdownColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (_birthDateError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _birthDateError!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),

                        // País de residencia
                        _buildDropdownField(
                          label: 'País de residencia',
                          value:
                              _countryController.text.isEmpty
                                  ? null
                                  : _countryController.text,
                          items: countries,
                          onChanged: (country) {
                            if (country != null) {
                              _countryController.text = country;
                            }
                          },
                        ),
                        const SizedBox(height: 40),

                        // Botón Siguiente
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _nextPage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              elevation: 3,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Text(
                                  'Siguiente',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Función para obtener el nombre del mes
  String _getMonthName(int month) {
    switch (month) {
      case 1:
        return 'Enero';
      case 2:
        return 'Febrero';
      case 3:
        return 'Marzo';
      case 4:
        return 'Abril';
      case 5:
        return 'Mayo';
      case 6:
        return 'Junio';
      case 7:
        return 'Julio';
      case 8:
        return 'Agosto';
      case 9:
        return 'Septiembre';
      case 10:
        return 'Octubre';
      case 11:
        return 'Noviembre';
      case 12:
        return 'Diciembre';
      default:
        return month.toString();
    }
  }

  Widget _buildConsentPage() {
    // Estado para controlar expansión de paneles
    final isRequiredExpanded = ValueNotifier<bool>(true);
    final isMySugrExpanded = ValueNotifier<bool>(true);

    // Función para abrir modal de "Leer más"
    void _showReadMoreDialog(String title, String content) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Text(
                        content,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(foregroundColor: Colors.blue),
                      child: const Text('Cerrar'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    // Definición de función para crear secciones de consentimiento
    Widget _buildConsentItem({
      required bool value,
      required Function(bool?) onChanged,
      required String text,
      required bool isRequired,
      required String readMoreTitle,
      required String readMoreContent,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.scale(
              scale: 1.1,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                      children: [
                        TextSpan(text: text),
                        if (isRequired)
                          const TextSpan(
                            text: ' *',
                            style: TextStyle(color: Colors.red),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap:
                        () =>
                            _showReadMoreDialog(readMoreTitle, readMoreContent),
                    child: const Text(
                      'Leer más',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Widget para crear secciones expandibles
    Widget _buildExpandableSection({
      required String title,
      required ValueNotifier<bool> isExpanded,
      required List<Widget> children,
      required bool isRequired,
    }) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Encabezado expandible
            InkWell(
              onTap: () => isExpanded.value = !isExpanded.value,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D3748),
                        ),
                        children: [
                          TextSpan(text: title),
                          if (isRequired)
                            const TextSpan(
                              text: ' *',
                              style: TextStyle(color: Colors.red),
                            ),
                        ],
                      ),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: isExpanded,
                      builder: (context, expanded, _) {
                        return Icon(
                          expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: Colors.blue,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Contenido expandible
            ValueListenableBuilder<bool>(
              valueListenable: isExpanded,
              builder: (context, expanded, _) {
                return AnimatedCrossFade(
                  firstChild: Container(),
                  secondChild: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: children),
                  ),
                  crossFadeState:
                      expanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 300),
                );
              },
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: true,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Decorative lines and header
                    const SizedBox(height: 20),
                    const Text(
                      'Política de privacidad',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A365D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 15,
                          color: Color(0xFF4A5568),
                        ),
                        children: [
                          TextSpan(
                            text:
                                'Acepta todos los consentimientos obligatorios',
                          ),
                          TextSpan(
                            text: '*',
                            style: TextStyle(color: Colors.red),
                          ),
                          TextSpan(text: ' para crear tu cuenta.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Sección principal de consentimientos
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Título de sección
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: const Text(
                                'Consentimientos para la cuenta',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2D3748),
                                ),
                              ),
                            ),

                            // Consentimientos obligatorios
                            _buildExpandableSection(
                              title: 'Consentimientos obligatorios',
                              isExpanded: isRequiredExpanded,
                              isRequired: true,
                              children: [
                                _buildConsentItem(
                                  value: _acceptedTerms,
                                  onChanged:
                                      (val) => setState(
                                        () => _acceptedTerms = val ?? false,
                                      ),
                                  text:
                                      'Aceptación y Uso General: Al descargar o utilizar Karbs, usted (el “Usuario”) acepta estos Términos y Condiciones en su totalidad.',
                                  isRequired: true,
                                  readMoreTitle: 'Términos y Condiciones',
                                  readMoreContent:
                                      'Aceptación y Uso General: Al descargar o utilizar Karbs, usted (el “Usuario”) acepta estos Términos y Condiciones en su totalidad. Karbs es una aplicación móvil colombiana desarrollada como proyecto académico para apoyo en el manejo de la diabetes tipo 1. Actualmente se distribuye de forma privada (fase de grado), por lo que su uso está limitado a usuarios autorizados. Sin embargo, estos términos aplican a todo usuario que emplee la aplicación. Si no está de acuerdo con alguna disposición, por favor absténgase de usar Karbs. \n\n Naturaleza de la Aplicación – No Sustituye la Consulta Médica: Karbs no es un dispositivo médico ni ofrece diagnóstico profesional. En ningún caso la aplicación sustituye una consulta médica presencial ni la atención hospitalaria de emergencia. Karbs se ofrece únicamente como una herramienta de apoyo y educación para ayudar a los usuarios a registrar y monitorear datos relacionados con su diabetes (como niveles de glucosa, consumo de carbohidratos e insulina administrada), pero no reemplaza el asesoramiento, diagnóstico o tratamiento brindado por profesionales de la salud. Antes de tomar cualquier decisión médica o de ajustar su tratamiento, el Usuario debe consultar con su médico u otro profesional de la salud calificado. Karbs no atiende situaciones de urgencia médica; en casos de emergencia, debe buscar asistencia médica inmediata. \n\n Edad Mínima y Usuarios Menores de Edad: El uso de Karbs está dirigido principalmente a adultos. Los Usuarios deben ser mayores de 18 años para crear una cuenta y usar la aplicación por sí mismos. En caso de menores de edad con diabetes tipo 1, se permite su uso únicamente bajo la supervisión y registro de un padre, madre o representante legal. El adulto responsable deberá crear la cuenta y proporcionar las autorizaciones correspondientes, asumiendo la responsabilidad por el uso de la app por parte del menor. Esto se debe a que la ley colombiana restringe el tratamiento de datos personales de niños, niñas y adolescentes, salvo bajo condiciones especiales de autorización por sus representantes. Al registrar a un menor, el representante legal declara que cuenta con la patria potestad o tutela, y que otorga el consentimiento informado para el uso de Karbs en nombre del menor. Karbs se reserva el derecho de cancelar o suspender cuentas que sean utilizadas por menores sin el debido consentimiento adulto. \n\n Recolección de Datos y Privacidad: Al utilizar Karbs, usted acepta que la aplicación recopile y trate ciertos datos personales necesarios para su funcionamiento. Estos datos pueden incluir información personal (edad, género) y datos de salud sensibles (niveles de glucosa, consumo de carbohidratos, dosis de insulina administrada, entre otros). Toda la recolección y uso de datos se hace conforme a la legislación colombiana de protección de datos personales (Ley 1581 de 2012 y normas reglamentarias) y a la Política de Privacidad de Karbs (descrita más adelante). Los datos de salud se consideran “datos sensibles”, los cuales tienen especial protección legal. Karbs solicitará su autorización explícita para tratar estos datos y le informa que usted no está obligado a autorizar el tratamiento de datos sensibles; cualquier consentimiento que brinde será expreso y voluntario, de acuerdo con la ley. En todo caso, la negativa a proporcionar ciertos datos podría limitar las funcionalidades de la aplicación. Para detalles sobre cómo se gestionan sus datos (finalidades, medidas de seguridad, derechos, etc.), consulte la sección de Política de Privacidad. \n\n Funcionamiento y Alcance de la Comunidad: Karbs ofrece una sección de “Comunidad” donde se puede acceder a contenido proporcionado por grupos de interés, fundaciones u organizaciones relacionadas con la diabetes. Esta sección tiene fines informativos y de acompañamiento comunitario, pero no es un chat ni una red social de comunicación directa entre usuarios. Los usuarios no pueden publicar información personal ni enviar mensajes privados a través de Karbs. Cualquier contenido de comunidad provisto por terceros (por ejemplo, noticias, eventos o recursos de fundaciones) es moderado o seleccionado únicamente con propósitos informativos. Karbs no garantiza la veracidad ni se hace responsable del contenido generado por terceros en la sección de Comunidad, ni de las opiniones expresadas por organizaciones externas. Asimismo, la aplicación puede incluir hipervínculos o referencias a sitios web externos de dichas organizaciones; dichos enlaces son proporcionados para conveniencia del Usuario, pero Karbs no controla ni asume responsabilidad por el contenido o las prácticas de privacidad de sitios web o aplicaciones de terceros. Se recomienda al Usuario verificar por sí mismo la confiabilidad de cualquier información obtenida en la sección de Comunidad y, ante dudas médicas, siempre consultar con profesionales. \n\n Obligaciones y Uso Adecuado por el Usuario: Al usar Karbs, usted se compromete a: (i) proporcionar información veraz, exacta y actualizada sobre su perfil y sus datos de salud ingresados. La utilidad de la aplicación depende de la precisión de los datos que ingrese el Usuario; Karbs no se hace responsable por resultados o recordatorios inexactos derivados de datos incompletos o erróneos ingresados por el Usuario. (ii) Usar la aplicación de forma diligente y únicamente con los fines previstos (seguimiento de su salud), absteniéndose de emplearla para cualquier actividad ilícita, inapropiada o que viole estos Términos. (iii) Mantener la confidencialidad de sus credenciales de acceso (si la aplicación requiere iniciar sesión) y notificar de inmediato a los desarrolladores de Karbs ante cualquier uso no autorizado de su cuenta o brecha de seguridad que detecte. (iv) Abstenerse de intentar acceder al código fuente, ingeniería inversa, explotación de vulnerabilidades o cualquier forma de modificación no autorizada de la aplicación. El Usuario tampoco deberá usar mecanismos automatizados (bots, scripts) para interactuar con Karbs ni sobrecargar su infraestructura. \n\n Limitaciones de Responsabilidad: Karbs se proporciona “tal cual” como una herramienta complementaria de salud. Aunque buscamos ofrecer un servicio útil y confiable, no garantizamos resultados exactos ni la disponibilidad ininterrumpida de la aplicación. El Usuario reconoce que utiliza Karbs bajo su propia responsabilidad. En la máxima medida permitida por la ley, los desarrolladores de Karbs no serán responsables por daños directos, indirectos, incidentales o consecuentes derivados del uso o incapacidad de uso de la aplicación, incluyendo, pero no limitado a, lesiones, complicaciones de salud, pérdidas de datos, o daños patrimoniales. En particular, se excluye cualquier responsabilidad derivada de que un Usuario tome decisiones médicas basadas únicamente en la información provista por Karbs, ignorando el consejo médico profesional. El Usuario entiende que Karbs es un apoyo informativo y acepta que cualquier acción relacionada con su tratamiento médico la realiza bajo su propio criterio y confirmación con profesionales. Asimismo, aunque se implementan medidas de seguridad, Karbs no puede garantizar protección absoluta contra todos los riesgos cibernéticos; el Usuario asume los riesgos inherentes a la transmisión y almacenamiento de datos en dispositivos electrónicos. \n\n Propiedad Intelectual: La aplicación Karbs, incluyendo su nombre, logotipo, código, diseño, y contenidos originales, es propiedad intelectual de sus desarrolladores (o de la institución académica correspondiente) y está protegida por las leyes de derecho de autor y propiedad industrial. Se otorga al Usuario una licencia limitada, no exclusiva, revocable e intransferible para utilizar Karbs en su dispositivo personal con el único fin de su uso privado no comercial en el manejo de la diabetes. El Usuario no adquiere ningún derecho de propiedad sobre la aplicación ni sus elementos por el mero uso de ésta. Queda prohibida la reproducción, distribución, comunicación pública, transformación o cualquier explotación no autorizada de Karbs o de sus contenidos, salvo consentimiento previo y por escrito de los titulares de los derechos. Igualmente, está prohibido usar marcas, logos u otros signos distintivos asociados a Karbs sin autorización. \n\n Modificaciones y Vigencia de los Términos: Estos Términos y Condiciones podrán actualizarse o modificarse periódicamente. Karbs notificará al Usuario sobre cambios sustanciales ya sea a través de la misma aplicación (por medio de avisos emergentes, banners o al iniciar sesión) o por los medios de contacto registrados, de conformidad con la normatividad aplicable. La continuación en el uso de Karbs después de la notificación de cambios constituirá la aceptación de las modificaciones. Se recomienda revisar ocasionalmente esta sección para estar al tanto de las condiciones vigentes. En caso de no aceptar una actualización de los términos, el Usuario deberá discontinuar el uso de la aplicación y podrá solicitar la cancelación de su cuenta y la eliminación de sus datos. \n\n Ley Aplicable y Contacto: Al ser Karbs un desarrollo realizado en Colombia y orientado a usuarios en Colombia, la interpretación y cumplimiento de estos Términos se regirá por las leyes de la República de Colombia. Cualquier disputa o reclamación relacionada con la aplicación se someterá a la jurisdicción de los tribunales colombianos, según las normas de competencia vigentes. Si el Usuario tiene preguntas, inquietudes o requiere asistencia relacionada con estos Términos y Condiciones, puede contactar al equipo de desarrollo de Karbs a través de los canales provistos (por ejemplo, correo electrónico de soporte o formulario de contacto en la aplicación). Estaremos atentos para brindar aclaraciones adicionales.',
                                ),
                                _buildConsentItem(
                                  value: _acceptedPrivacy,
                                  onChanged:
                                      (val) => setState(
                                        () => _acceptedPrivacy = val ?? false,
                                      ),
                                  text:
                                      'La presente Política de Privacidad describe cómo Karbs recopila, utiliza, almacena y protege los datos personales de los usuarios, en cumplimiento de las leyes colombianas de protección de datos (especialmente la Ley Estatutaria 1581 de 2012 y sus decretos reglamentarios). ',
                                  isRequired: true,
                                  readMoreTitle: 'Política de Privacidad',
                                  readMoreContent:
                                      'La presente Política de Privacidad describe cómo Karbs recopila, utiliza, almacena y protege los datos personales de los usuarios, en cumplimiento de las leyes colombianas de protección de datos (especialmente la Ley Estatutaria 1581 de 2012 y sus decretos reglamentarios). Para Karbs, la privacidad y seguridad de la información de nuestros usuarios es prioritaria. Al usar Karbs, usted está confiando datos sensibles de salud a la aplicación; por ello, adoptamos las mejores prácticas y medidas necesarias para resguardar su información. Cabe destacar que la protección de los datos personales es un aspecto fundamental en las aplicaciones de salud, dado que los datos de salud se consideran especialmente sensibles y requieren medidas de seguridad de alto nivel, incluyendo el consentimiento informado del paciente. A continuación, se detalla nuestra política. \n\n 1. Datos Personales Recopilados: Karbs le solicitará y procesará únicamente los datos personales pertinentes para cumplir con su propósito de ayudar en el control de la diabetes tipo 1. Los datos que podemos recopilar incluyen: \n\n Información de registro: edad, género y (en su caso) datos del responsable a cargo si el usuario es menor de edad. \n\n Datos de salud ingresados por el Usuario: niveles de glucosa en sangre, cantidad de carbohidratos consumidos, dosis de insulina administrada, fechas y horas de registros, y eventualmente otra información relacionada con la condición diabética (por ejemplo, notas sobre estado físico, síntomas u otra métrica que la aplicación pudiera habilitar). Estos datos relacionados con la salud son considerados datos personales sensibles según la ley colombiana. \n\n Datos de uso de la aplicación: de forma limitada, Karbs podría registrar información técnica necesaria para su funcionamiento y mejora, como la versión de la app, tipo de dispositivo o sistema operativo, frecuencia de uso, logs de errores, etc. (No obstante, dado que Karbs es actualmente una aplicación de distribución privada, estos datos técnicos se utilizan solo con fines de soporte y mejora del proyecto académico, y no para fines comerciales). \n\n No se recopilan datos de localización ni contactos: Karbs no accede a su ubicación GPS, cámara, micrófono, ni a sus listas de contactos. Tampoco recopila identificadores únicos del dispositivo más allá de lo imprescindible para el funcionamiento local de la base de datos. En general, nos limitamos a los datos que usted voluntariamente suministra al interactuar con la aplicación. \n\n 2. Finalidad del Tratamiento: Los datos recopilados serán utilizados exclusivamente para los siguientes propósitos: \n\n Personalización de la experiencia: Algunos datos, como su edad o patrones de uso, pueden permitir a Karbs adaptar ciertas recomendaciones generales o contenidos informativos. Por ejemplo, la aplicación podría mostrar contenido de comunidad relevante a su rango de edad (p. ej., contenido para jóvenes con diabetes vs. adultos) o destacar fundaciones y grupos de apoyo locales. Nota: Karbs no realiza diagnósticos automatizados ni le sugiere cambios específicos de tratamiento, solo organiza y presenta la información que usted ingresa. Cualquier sugerencia general (como tips nutricionales o de estilo de vida) tiene carácter informativo y no personaliza sin intervención profesional. \n\n 3. Base Legal y Consentimiento: En Colombia, el tratamiento de datos personales se rige por principios de legalidad, necesidad, libertad, seguridad, entre otros. La base legal principal para el tratamiento de sus datos en Karbs es su consentimiento libre, previo, expreso e informado, dado voluntariamente al registrarse y aceptar esta Política. En particular, al ser datos de salud información sensible, requieren de su autorización explícita para ser tratados. Le informamos que, conforme a la ley, usted no está obligado a autorizar el tratamiento de sus datos sensibles; dicha autorización es facultativa. Sin embargo, debido a la naturaleza de Karbs, la mayoría de sus funcionalidades dependen de procesar datos de salud (p. ej., niveles de glucosa). Por tanto, si decide no suministrar o no autorizar el uso de esos datos, es posible que no pueda usar adecuadamente la aplicación. Karbs siempre le solicitará su consentimiento en forma clara antes de la recolección de cualquier dato personal. Este consentimiento podrá darse mediante la aceptación electrónica de esta política y los términos al instalar o registrarse en la app, o mediante configuraciones específicas dentro de la misma. \n\n Si en algún momento quisiéramos tratar sus datos para una finalidad distinta a las aquí establecidas (por ejemplo, incorporar una nueva funcionalidad que implique uso diferente de la información), le notificaremos y solicitaremos un nuevo consentimiento. En ausencia de dicho consentimiento, sus datos no serán usados para la nueva finalidad. \n\n 4. Almacenamiento y Medidas de Seguridad: Karbs almacena sus datos personales en la base de datos de firestore. Esto significa que su información va a estar disponible cada vez que use Karbs en su modalidad actual, la información recolectada no está interconectada a Internet para acceso por terceros, es decir, sus datos solo pueden ser accedidos por usted mismo (y su representante legal en caso de menores de edad) a través de la aplicación en su dispositivo. Nadie más puede ver esos datos a menos que usted decida compartirlos manualmente (por ejemplo, mostrarle su celular a su médico tratante) o salvo que la ley o una orden judicial requiera su divulgación a alguna autoridad competente. \n\n 5. Comunicación de Datos a Terceros: No compartimos ni divulgamos sus datos personales a terceros para fines comerciales, publicitarios o de otra índole ajena a las finalidades expresadas. Al ser Karbs un proyecto privado, no hay integraciones con anunciantes, redes sociales u otras compañías que reciban sus datos. Tampoco se habilitan funcionalidades de publicación en línea de sus registros de salud, garantizando así que su información no será vista por otros usuarios de la aplicación ni publicada automáticamente en ninguna plataforma. Solo en las circunstancias limitadas que describimos a continuación podrían sus datos ser comunicados fuera de la aplicación, y siempre de forma coherente con la ley. \n\n 6. Derechos de los Titulares de Datos: Como titular de sus datos personales, la ley colombiana le reconoce diversos derechos ARCO (Acceso, Rectificación, Cancelación, Oposición), entre otros. En cumplimiento de los artículos 8 y 9 de la Ley 1581 de 2012, le garantizamos los siguientes derechos: \n\n Derecho de Acceso: Usted puede solicitar en cualquier momento conocer qué datos personales suyos están siendo tratados en Karbs, el origen de esos datos (si no fueron proporcionados directamente por usted) y las finalidades del tratamiento que se les está dando. \n\n Derecho de Rectificación y Actualización: Si alguno de sus datos es inexacto, incompleto o desactualizado (por ejemplo, si ingresa por error un valor de glucosa incorrecto, o cambia su condición médica), usted tiene derecho a corregir o actualizar esa información. \n\n Derecho de Cancelación/Supresión: También tiene derecho a solicitar la eliminación de sus datos personales de nuestras bases de datos. En contextos prácticos, usted puede lograr esto desinstalando la aplicación (lo que elimina la base de datos local que contiene sus datos). \n\n Derecho a presentar quejas: Si usted considera que se ha vulnerado cualquiera de sus derechos en materia de protección de datos, tiene derecho a presentar consultas o reclamos ante Karbs y, si no obtiene respuesta satisfactoria, puede elevar su queja ante la Superintendencia de Industria y Comercio (SIC), que es la autoridad de protección de datos en Colombia, para que esta entidad administre su petición. \n\n 7. Tratamiento de Datos de Niños, Niñas y Adolescentes: Karbs entiende la delicadeza de tratar datos personales de menores de edad. Conforme a la Ley 1581 y el Decreto 1377 de 2013, el tratamiento de datos de menores está prohibido salvo que se cuente con la autorización expresa de sus representantes legales y se asegure el respeto del interés superior del menor. En virtud de ello, nuestra política con respecto a usuarios menores es la siguiente: \n\n Consentimiento del representante legal: Si el usuario es menor de 18 años, requiere que uno de sus padres, tutor o custodio legal autorice en su nombre la creación de la cuenta y el ingreso de datos en Karbs. El responsable deberá leer y aceptar estos términos, la presente política de privacidad y el consentimiento informado, dando permiso para el tratamiento de la información del menor. Esta autorización incluye los datos personales del menor y sus datos de salud. \n\n Uso adecuado bajo supervisión: El tutor que autoriza el uso de Karbs para un menor debe acompañar y supervisar la actividad del menor en la aplicación, especialmente si este es de corta edad. Recomendamos que el adulto sea quien ingrese inicialmente los datos del perfil del menor y configure la aplicación, y que posteriormente guíe al menor en el registro de sus lecturas de glucosa o insumos. Karbs no sustituye en modo alguno la guía y cuidado que los padres y médicos brindan a los niños con diabetes.\n\n 8. Conservación de la Información: Los datos personales serán conservados únicamente durante el tiempo que sea necesario para cumplir las finalidades establecidas. Dado que en Karbs el almacenamiento es local, sus datos permanecerán en su dispositivo hasta que usted decida eliminarlos o desinstalar la app. \n\n 9. Transferencias Internacionales: Actualmente Karbs no transfiere datos a otros países ni utiliza servicios en la nube internacionales. Toda la información permanece en el dispositivo del Usuario dentro del territorio donde este se encuentre. En el futuro, si alguna funcionalidad llegara a implicar almacenamiento en servidores o servicios fuera de Colombia, nos aseguraremos de que dichos servicios ofrezcan niveles adecuados de protección de datos (por ejemplo, cumplan con estándares internacionales o que exista autorización legal para la transferencia). Dicho escenario sería comunicado oportunamente en una actualización de esta política y se solicitaría su consentimiento si la ley así lo requiere. \n\n 10. Actualizaciones de esta Política: Esta Política de Privacidad puede ser modificada con el tiempo, particularmente si Karbs evoluciona hacia una versión pública o incorpora nuevas funcionalidades. Cualquier cambio material le será informado a los usuarios a través de la aplicación (por ejemplo, mediante un aviso emergente al abrir la app después de la actualización, o un mensaje al correo registrado si aplicara) antes de que la nueva política entre en vigor. Publicaremos la nueva política indicando la fecha de última actualización. Si usted continúa utilizando Karbs luego de haber sido notificado de cambios en la política, entenderemos que acepta los términos revisados. No obstante, si usted no está de acuerdo con alguna modificación, puede ejercer sus derechos (como retirar su consentimiento y desinstalar la aplicación). La versión vigente de la Política de Privacidad estará siempre disponible para su consulta dentro de la app o mediante solicitud al equipo de Karbs. \n\n 11. Información de Contacto: Para consultas, reclamos o ejercicios de derechos relacionados con datos personales, puede contactarse con el equipo responsable de Karbs a través de los siguientes medios: \n\n Correo electrónico: soporte.karbs@[ejemplo].com (Correo provisional para contacto del proyecto. Aquí puede solicitar información sobre sus datos o enviar cualquier duda sobre privacidad). \n\n Al escribirnos, por favor provea su nombre de usuario o el correo con el que se registró en Karbs (si aplica), y detalle la solicitud relacionada con datos personales. Les responderemos a la mayor brevedad posible y dentro de los plazos legales. \n\n Adicionalmente, reiteramos que la autoridad nacional en materia de protección de datos personales es la Delegatura para la Protección de Datos Personales de la Superintendencia de Industria y Comercio (SIC). Su sitio web oficial (www.sic.gov.co) contiene información sobre cómo presentar peticiones o reclamos relacionados con datos personales. Esperamos que nunca sea necesario llegar a esa instancia y nos comprometemos a trabajar de buena fe para resolver cualquier preocupación que tenga sobre la privacidad de sus datos en Karbs. \n\n  Al aceptar esta Política de Privacidad, usted manifiesta que ha sido informado de las condiciones sobre el tratamiento de sus datos personales, las finalidades, sus derechos y los medios para ejercerlos. Karbs se compromete a cumplir estrictamente lo aquí dispuesto, garantizando que sus datos se manejarán conforme a los principios de confidencialidad, seguridad, legalidad y utilidad.',
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              margin: const EdgeInsets.only(bottom: 12, top: 8),
                              child: const Text(
                                'Consentimiento Informado del Usuario',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2D3748),
                                ),
                              ),
                            ),

                            _buildExpandableSection(
                              title: 'Consentimientos obligatorios',
                              isExpanded: isMySugrExpanded,
                              isRequired: true,
                              children: [
                                _buildConsentItem(
                                  value: _acceptedkarbs2,
                                  onChanged:
                                      (val) => setState(
                                        () => _acceptedkarbs2 = val ?? false,
                                      ),
                                  text:
                                      'Antes de comenzar a usar Karbs, es importante que el Usuario (o su representante legal, en caso de menores) comprenda y acepte los alcances y limitaciones de la aplicación.',
                                  isRequired: true,
                                  readMoreTitle:
                                      'Consentimientos obligatorios',
                                  readMoreContent:
                                      'Antes de comenzar a usar Karbs, es importante que el Usuario (o su representante legal, en caso de menores) comprenda y acepte los alcances y limitaciones de la aplicación. A continuación se presenta el texto de consentimiento informado que debe ser leído y aceptado dentro de la app para poder continuar:\n\nDeclaración de Consentimiento Informado: Por medio de la presente, yo, el Usuario de la aplicación Karbs, manifiesto que:\n\n•	Entiendo la naturaleza de Karbs y sus límites: Reconozco que Karbs es una herramienta de soporte para manejo de mi diabetes tipo 1, no un proveedor de servicios médicos. Estoy consciente de que Karbs no sustituye de ninguna manera el asesoramiento médico profesional ni equivale a una consulta médica presencial, ni reemplaza la atención médica u hospitalaria de urgencia. Por lo tanto, me comprometo a no basar decisiones médicas críticas únicamente en la app y a consultar con mi endocrinólogo, médico tratante u otro profesional de la salud calificado ante cualquier duda, síntoma fuera de control o antes de realizar cambios en mi tratamiento.\n\n•	Asumo la responsabilidad del uso de la información: Comprendo que los contenidos y funciones de Karbs tienen fines educativos y de apoyo, y no constituyen consejo médico personalizado. Cualquier interpretación o acción que realice con base en los datos o recordatorios que proporcione Karbs será bajo mi propia responsabilidad y criterio. No ignoraré las recomendaciones médicas profesionales ni retrasaré la búsqueda de atención médica real a causa de lo que vea en Karbs[2]. Si la aplicación sugiere parámetros generales o me ofrece información de la comunidad, la tomaré únicamente como referencia informativa y no como diagnóstico o indicación médica definitiva.\n\n•	Consentimiento para tratamiento de mis datos personales: He leído y comprendido la Política de Privacidad de Karbs, y autorizo de manera libre, expresa y voluntaria a que la aplicación recolecte y trate mis datos personales, incluyendo datos sensibles de salud (tales como niveles de glucosa, carbohidratos ingeridos, insulina administrada y demás información relacionada con mi condición). Sé que la finalidad de recolectar estos datos es brindarme las funcionalidades de registro, seguimiento y apoyo educativo que ofrece Karbs, y estoy de acuerdo con ello. Entiendo que no estoy obligado a suministrar datos sensibles si no lo deseo, pero que la app depende de ellos para funcionar correctamente, por lo que voluntariamente decido proporcionarlos para obtener el beneficio de sus características[5]. Asimismo, autorizo el almacenamiento local de estos datos en mi dispositivo y acepto las medidas de seguridad y políticas de conservación explicadas. Estoy informado(a) de que en cualquier momento puedo ejercer mis derechos de acceso, actualización, rectificación y eliminación de mis datos, e incluso revocar este consentimiento, según la ley colombiana de protección de datos.\n\n•	Aceptación de Términos Legales: Confirmo que he leído y estoy de acuerdo tanto con los Términos y Condiciones de uso de Karbs como con la Política de Privacidad. He tenido la oportunidad de aclarar mis dudas y las condiciones me fueron explicadas de manera comprensible dentro de la aplicación. Al aceptar, consiento libremente quedar vinculado(a) por dichos términos y por este consentimiento. Comprendo que mi aceptación equivale jurídicamente a una firma y refleja mi voluntad de usar Karbs bajo las condiciones establecidas.\n\n•	Consulta y retiro: He sido informado(a) de que este consentimiento tendrá validez durante todo el tiempo que use la aplicación. No obstante, puedo retirarlo en cualquier momento si así lo decido, desinstalando la app o solicitando la baja de mi cuenta y la eliminación de mis datos. Entiendo que, de revocar mi consentimiento, podría perder acceso a las funciones de Karbs, pero tengo el derecho de hacerlo sin perjuicio de poder continuar con mi tratamiento médico por otros medios tradicionales\n\nConfirmación: Declaro que la decisión de usar Karbs es personal y voluntaria, y que la información proporcionada durante el registro es veraz. Al hacer clic en “Acepto” (o la acción equivalente dentro de la aplicación), reconozco que he leído completamente este Consentimiento Informado, comprendo su contenido y estoy de acuerdo con él. En consecuencia, procedo a aceptar los términos aquí descritos para empezar a utilizar la aplicación Karbs con pleno conocimiento de sus características y limitaciones.',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Botones de acción
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      child: Row(
                        children: [
                          // Botón Regresar
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.ease,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                foregroundColor: Colors.black54,
                                backgroundColor: Colors.white,
                                elevation: 2,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  side: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                              child: const Text(
                                'Regresar',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Botón Crear
                          Expanded(
                            child: ElevatedButton(
                              onPressed:
                                  _isLoading
                                      ? null
                                      : (_acceptedTerms &&
                                          _acceptedPrivacy &&
                                          _acceptedkarbs2)
                                      ? _register
                                      : null,

                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    (_acceptedTerms &&
                                            _acceptedPrivacy &&
                                            _acceptedkarbs2)
                                        ? Colors.blue
                                        : Colors.grey.shade300,
                                foregroundColor:
                                    (_acceptedTerms &&
                                            _acceptedPrivacy &&
                                            _acceptedkarbs2)
                                        ? Colors.white
                                        : Colors.black54,
                                elevation:
                                    (_acceptedTerms &&
                                            _acceptedPrivacy &&
                                            _acceptedkarbs2)
                                        ? 3
                                        : 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                disabledBackgroundColor: Colors.grey.shade300,
                                disabledForegroundColor: Colors.black38,
                              ),
                              child:
                                  _isLoading
                                      ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                      : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: const [
                                          Text(
                                            'Crear',
                                            style: TextStyle(fontSize: 16),
                                          ),
                                          SizedBox(width: 8),
                                          Icon(Icons.arrow_forward, size: 18),
                                        ],
                                      ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
