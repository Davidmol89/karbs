import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentIndex = 0;
  bool _usesInsulin = false;
  final TextEditingController _hypoController = TextEditingController();
  final TextEditingController _hyperController = TextEditingController();
  final TextEditingController _insulinRatioController = TextEditingController();

  void _nextPage() {
    if (_currentIndex < 4) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    } else {
      _submitUserInfo();
    }
  }

  Future<void> _submitUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    double insulinRatio = double.tryParse(_insulinRatioController.text) ?? 10.0;
    insulinRatio = insulinRatio.clamp(5.0, 20.0); // Validación

    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    await docRef.set({
      'firstLogin': false,
      'usesInsulin': _usesInsulin,
      'hypoglycemiaLimit': double.tryParse(_hypoController.text) ?? 70.0,
      'hyperglycemiaLimit': double.tryParse(_hyperController.text) ?? 180.0,
      'insulinRatio': insulinRatio,
    }, SetOptions(merge: true));

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  Widget _buildWelcomePage() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Main content
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Circular icons arrangement
                  SizedBox(
                    height: 300,
                    width: 300,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Water droplet icon (top)
                        Positioned(
                          top: 0,
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Color(0xFFD9F1FA),
                            child: Icon(
                              Icons.water_drop,
                              color: Color(0xFF60B7DE),
                              size: 32,
                            ),
                          ),
                        ),

                        // Heart rate icon (left)
                        Positioned(
                          left: 30,
                          top: 90,
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Color(0xFFE5E1F5),
                            child: Icon(
                              Icons.favorite,
                              color: Color(0xFF8B7FC0),
                              size: 32,
                            ),
                          ),
                        ),

                        // Food icon (right)
                        Positioned(
                          right: 30,
                          top: 90,
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Color(0xFFDBF1EF),
                            child: Icon(
                              Icons.restaurant,
                              color: Color(0xFF6EBFB8),
                              size: 32,
                            ),
                          ),
                        ),

                        // Exercise icon (bottom left)
                        Positioned(
                          left: 50,
                          bottom: 70,
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Color(0xFFDEF2DE),
                            child: Icon(
                              Icons.directions_run,
                              color: Color(0xFF78C278),
                              size: 32,
                            ),
                          ),
                        ),

                        // Injection icon (bottom right)
                        Positioned(
                          right: 50,
                          bottom: 70,
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Color(0xFFE8E0F4),
                            child: Icon(
                              Icons.vaccines,
                              color: Color(0xFF9D7EC9),
                              size: 32,
                            ),
                          ),
                        ),

                        // Pill icon (bottom)
                        Positioned(
                          bottom: 10,
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Color(0xFFE8E0F4),
                            child: Icon(
                              Icons.medication,
                              color: Color(0xFF9D7EC9),
                              size: 32,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Text message
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28.0,
                      vertical: 20.0,
                    ),
                    child: Text(
                      'Bienvenido a Karbs\n'
                      'Nos da mucho gusto conocerle. Para continuar, necesitamos algunos datos para que pueda disfrutar completamente de nuestra aplicación.',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF60B7DE),
                        height: 1.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // Bottom button
            Padding(
              padding: const EdgeInsets.only(
                left: 24.0,
                right: 24.0,
                bottom: 40.0,
              ),
              child: ElevatedButton(
                onPressed: _nextPage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF60B7DE),
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Siguiente',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsulinPage() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.vaccines, color: Color(0xFF60B7DE), size: 60),
              const SizedBox(height: 20),
              const Text(
                '¿Usa insulina?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Seleccione si está en tratamiento con insulina para configurar su experiencia en la aplicación.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              SwitchListTile(
                value: _usesInsulin,
                onChanged: (value) => setState(() => _usesInsulin = value),
                title: const Text('Estoy en tratamiento con insulina'),
                activeColor: Color(0xFF60B7DE),
              ),
              const SizedBox(height: 40),
              _nextButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlucoseLimitsPage() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.monitor_heart, color: Color(0xFF60B7DE), size: 60),
              const SizedBox(height: 20),
              const Text(
                '¿Cuáles son sus intervalos de glucosa?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              const Text(
                'Estos intervalos definen el gráfico y la dosis de insulina respecto al consumo de carbohidratos con el nivel de glucosa actual.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              const Text(
                'Puede ajustarlos más tarde en su perfil si su médico le recomienda otros valores.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              TextFormField(
                controller: _hypoController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Límite de hipoglucemia (mg/dL)',
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF60B7DE),
                      width: 2.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF0077B6),
                      width: 2.5,
                    ), // cuando tiene foco
                  ),
                  errorBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.red,
                      width: 2.0,
                    ), // si hay error
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.redAccent, width: 2.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _hyperController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Límite de hiperglucemia (mg/dL)',
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF60B7DE),
                      width: 2.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF0077B6),
                      width: 2.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),
              _nextButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsulinRatioPage() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.calculate, color: Color(0xFF60B7DE), size: 60),
              const SizedBox(height: 20),
              const Text(
                '¿Cuál es su relación insulina/carbohidrato?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              const Text(
                'Este valor representa cuántos gramos de carbohidratos cubre una unidad de insulina. El rango más común está entre 5 y 20.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Ejemplo: si su ratio es 10, significa que una unidad de insulina cubre 10g de carbohidratos.',
                textAlign: TextAlign.center,
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 30),
              TextFormField(
                controller: _insulinRatioController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Relación insulina/carbohidrato',
                  suffixText: 'g/U',
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF60B7DE),
                      width: 2.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(
                        0xFF0077B6,
                      ), // un azul más fuerte cuando tiene foco
                      width: 2.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),
              _nextButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinalPage() {
    return Scaffold(
      body: Column(
        children: [
          // Header con logo
          Stack(
            children: [
              // Curva azul de fondo
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Color(0xFF65B8E7), // Color azul de la app
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(180),
                    bottomRight: Radius.circular(180),
                  ),
                ),
              ),
              // Botón de retroceso
              Positioned(
                left: 20,
                top: 50,
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.chevron_left,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              // Logo central (gotas de agua)
              Positioned(
                top: 60,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 30,
                      backgroundImage: AssetImage('assets/images/logo.png'),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Contenido principal
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  SizedBox(height: 20),
                  // Texto de bienvenida
                  Text(
                    '¡Hola!',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 32,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Con App Karbs tendrá:',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 22,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  SizedBox(height: 30),

                  // Características con iconos
                  _featureItem(
                    icon: Icons.pie_chart,
                    text: 'Gráficas e informes',
                  ),
                  SizedBox(height: 20),
                  _featureItem(
                    icon: Icons.restaurant,
                    text: 'Contador de\ncarbohidratos',
                  ),
                  SizedBox(height: 20),
                  _featureItem(
                    icon: Icons.smartphone,
                    text: 'Registro de glucosa',
                  ),
                  Spacer(),

                  // Botón de OK
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.only(bottom: 40),
                    child: ElevatedButton(
                      onPressed: () {
                        _submitUserInfo();
                      },

                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF65B8E7),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                      child: Text(
                        'OK',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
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

  Widget _circleIcon(IconData icon, Color bgColor, Color iconColor) {
    return CircleAvatar(
      radius: 32,
      backgroundColor: bgColor,
      child: Icon(icon, color: iconColor, size: 32),
    );
  }

  Widget _nextButton() {
    return Padding(
      padding: const EdgeInsets.only(left: 24.0, right: 24.0, bottom: 40.0),
      child: ElevatedButton(
        onPressed: _nextPage,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF60B7DE),
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
        child: const Text(
          'Siguiente',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  // Widget para crear cada ítem de característica con ícono
  Widget _featureItem({required IconData icon, required String text}) {
    return Row(
      children: [
        // Círculo con ícono
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color(
              0xFFE6F4FA,
            ), // Azul muy claro para el fondo del círculo
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Color(0xFF65B8E7), size: 28),
        ),
        SizedBox(width: 15),
        // Texto de la característica
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Color(0xFF65B8E7),
              fontSize: 18,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildWelcomePage(),
      _buildInsulinPage(),
      _buildInsulinRatioPage(), // <-- ¡Nueva pantalla aquí!
      _buildGlucoseLimitsPage(),
      _buildFinalPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: PageView.builder(
          controller: _controller,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemCount: pages.length,
          itemBuilder:
              (context, index) => Padding(
                padding: const EdgeInsets.all(16),
                child: pages[index],
              ),
        ),
      ),
    );
  }
}