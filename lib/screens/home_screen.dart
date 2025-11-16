import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:karbs/screens/food_egistry_screen.dart';
import 'package:karbs/utils/constants.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karbs/services/auth_service.dart';
import 'package:karbs/widgets/glucose_chart.dart';
import 'package:karbs/widgets/glucose_form.dart';
import 'package:karbs/widgets/carbs_form.dart';
import 'package:karbs/screens/recommendations_screen.dart';
import 'package:karbs/screens/account_screen.dart';
import 'package:karbs/screens/records_screen.dart';
import 'package:karbs/screens/login_screen.dart';
import 'package:karbs/screens/help_messages_screen.dart';
import 'package:karbs/models/user.dart' as app_user;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:karbs/screens/report_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _isAdmin = false;
  DateTime? _lastBackPressed;
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  bool _isFabExpanded = false;
  late AnimationController _fabAnimationController;
  late Animation<double> _fabAnimation;

  final List<Widget> _pages = [
    const HomeContent(),
    const RecordsScreen(),
    const RecommendationsScreen(),
    const ReportsScreen(),
    const AccountScreen(),
  ];

  final List<Widget> _adminPages = [
    const HomeContent(),
    const RecordsScreen(),
    const RecommendationsScreen(),
    const HelpMessagesScreen(),
    const ReportsScreen(),
    const FoodRegistryScreen(),
    const AccountScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabAnimationController, curve: Curves.easeInOut),
    );
  }
  @override
  void dispose() {
    _fabAnimationController.dispose();
    super.dispose();
  }

  void _toggleFab() {
    setState(() {
      _isFabExpanded = !_isFabExpanded;
    });
    
    if (_isFabExpanded) {
      _fabAnimationController.forward();
    } else {
      _fabAnimationController.reverse();
    }
  }

  void _closeFab() {
    if (_isFabExpanded) {
      setState(() {
        _isFabExpanded = false;
      });
      _fabAnimationController.reverse();
    }
  }

  
  Widget _buildFabOption({
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required VoidCallback onPressed,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Etiqueta del botón
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textColor,
            ),
          ),
        ),
        
        const SizedBox(width: 12),
        
        // Botón flotante
        FloatingActionButton(
          heroTag: label, // Necesario para múltiples FABs
          onPressed: onPressed,
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          elevation: 6,
          mini: true,
          child: Icon(icon, size: 20),
        ),
      ],
    );
  }
  void _loadUserData() async {
    if (_currentUser == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .get();

      if (doc.exists) {
        final userData = doc.data()!;
        final user = app_user.User.fromFirestore(userData);
        setState(() {
          _isAdmin = user.isAdmin();
        });
      }
    } catch (e) {
      print('Error al cargar datos del usuario: $e');
    }
  }

  void _onItemTapped(int index) {
    _closeFab(); // Cerrar FAB al cambiar de pestaña
    setState(() => _selectedIndex = index);
  }

  Future<bool> _onWillPop() async {
    if (_isFabExpanded) {
      _closeFab();
      return false;
    }
    
    final now = DateTime.now();
    if (_lastBackPressed == null || now.difference(_lastBackPressed!) > const Duration(seconds: 2)) {
      _lastBackPressed = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presiona otra vez para salir'),
          duration: Duration(seconds: 2),
        ),
      );
      return false;
    }

    await SystemChannels.platform.invokeMethod<void>('SystemNavigator.pop');
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pages = _isAdmin ? _adminPages : _pages;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: GestureDetector(
          onTap: _closeFab, // Cerrar FAB al tocar fuera
          child: pages[_selectedIndex],
        ),        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
              selectedItemColor: AppColors.primaryColor,
              unselectedItemColor: Colors.grey,
              showUnselectedLabels: true,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              elevation: 0,
              selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              unselectedLabelStyle: GoogleFonts.poppins(),
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Inicio',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.history),
                  label: 'Registros',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.recommend),
                  label: 'Recomendaciones',
                ),
                //const BottomNavigationBarItem(
                //  icon: Icon(Icons.newspaper),
                //  label: 'Noticias',
                //),
                if (_isAdmin) ...[
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.support_agent),
                    label: 'Mensajes',
                  ),
                ],
                const BottomNavigationBarItem(
                  icon: Icon(Icons.dock),
                  label: 'Informes',
                ),
                                if (_isAdmin) ...[
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.food_bank),
                    label: 'Alimentos',
                  ),
                ],
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Perfil',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



class HomeContent extends StatelessWidget {
  const HomeContent({super.key});
  
  Future<String> _fetchFullName(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data();
      if (data != null) {
        final name = data['name'] ?? '';
        final lastName = data['lastName'] ?? '';
        return [name, lastName].where((e) => e.isNotEmpty).join(' ').trim();
      }
    } catch (e) {
      debugPrint('Error al obtener nombre completo: $e');
    }
    return 'Usuario';
  }

  // Cambiar a Stream para obtener datos en tiempo real
  Stream<Map<String, dynamic>> _getLastRecordsStream(String userId) {
    final glucoseStream = FirebaseFirestore.instance
        .collection('glucoseRecords')
        .where('userId', isEqualTo: userId)
        .orderBy('dateTime', descending: true)
        .limit(1)
        .snapshots();

    final carbsStream = FirebaseFirestore.instance
        .collection('carbsRecords')
        .where('userId', isEqualTo: userId)
        .orderBy('dateTime', descending: true)
        .limit(1)
        .snapshots();

    return glucoseStream.asyncMap((glucoseSnapshot) async {
      final carbsSnapshot = await carbsStream.first;
      
      final glucose = glucoseSnapshot.docs.isNotEmpty
          ? glucoseSnapshot.docs.first.data()['value'].toString()
          : 'N/A';
      final carbs = carbsSnapshot.docs.isNotEmpty
          ? carbsSnapshot.docs.first.data()['carbs'].toString()
          : 'N/A';

      return {'glucose': glucose, 'carbs': carbs};
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userStream = authService.user;

    return StreamBuilder<app_user.User?>(
      stream: userStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          });
          return const Center(child: Text('Cargando sesión...'));
        }

        final currentUser = snapshot.data!;

        return FutureBuilder<String>(
          future: _fetchFullName(currentUser.uid),
          builder: (context, nameSnapshot) {
            final userName = nameSnapshot.data ?? 'Usuario';

            return Scaffold(
              backgroundColor: const Color.fromARGB(255, 255, 255, 255),
              body: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    automaticallyImplyLeading: false,
                    expandedHeight: 210.0,
                    floating: false,
                    pinned: true,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primaryColor.withOpacity(0.8),
                              AppColors.primaryColor,
                            ],
                          ),
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(30),
                            bottomRight: Radius.circular(30),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 50),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '¡Hola, ${(userName.length > 15 ? userName.substring(0, 10) : userName)}!',
                                        style: GoogleFonts.poppins(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        'Bienvenido a su control diario',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white.withOpacity(0.85),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.logout_rounded, color: Colors.white),
                                      onPressed: () async {
                                        bool confirm = await showDialog(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: Text('Cerrar sesión', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                                                content: Text('¿Estás seguro que deseas cerrar tu sesión?', style: GoogleFonts.poppins()),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(context, false),
                                                    child: Text('Cancelar', style: GoogleFonts.poppins(color: Colors.grey)),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () => Navigator.pop(context, true),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: Colors.red,
                                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                                    ),
                                                    child: Text('Cerrar Sesión', style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                                                  ),
                                                ],
                                              ),
                                            ) ??
                                            false;

                                        if (confirm) {
                                          await authService.logout();
                                          if (context.mounted) {
                                            Navigator.pushReplacement(
                                              context,
                                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              // StreamBuilder para datos en tiempo real
                              StreamBuilder<Map<String, dynamic>>(
                                stream: _getLastRecordsStream(currentUser.uid),
                                builder: (context, recordsSnapshot) {
                                  if (!recordsSnapshot.hasData) {
                                    return Row(
                                      children: [
                                        _buildInfoCard(
                                          title: 'Última glucosa', 
                                          value: '...', 
                                          unit: 'mg/dL', 
                                          icon: Icons.water_drop_rounded, 
                                          color: Colors.blue
                                        ),
                                        const SizedBox(width: 10),
                                        _buildInfoCard(
                                          title: 'Carbos hoy', 
                                          value: '...', 
                                          unit: 'g', 
                                          icon: Icons.restaurant_rounded, 
                                          color: Colors.orange
                                        ),
                                      ],
                                    );
                                  }

                                  final records = recordsSnapshot.data!;
                                  final glucoseValue = records['glucose'];
                                  final carbsValue = records['carbs'];

                                  return Row(
                                    children: [
                                      _buildInfoCard(
                                        title: 'Última glucosa', 
                                        value: glucoseValue, 
                                        unit: 'mg/dL', 
                                        icon: Icons.water_drop_rounded, 
                                        color: Colors.blue
                                      ),
                                      const SizedBox(width: 10),
                                      _buildInfoCard(
                                        title: 'Carbos hoy', 
                                        value: carbsValue, 
                                        unit: 'g', 
                                        icon: Icons.restaurant_rounded, 
                                        color: Colors.orange
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tu progreso', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textColor)),
                                  const SizedBox(height: 10),
                                  GlucoseChart(userId: currentUser.uid),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          DefaultTabController(
                            length: 2,
                            child: Column(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: TabBar(
                                    labelColor: AppColors.primaryColor,
                                    unselectedLabelColor: Colors.grey,
                                    indicator: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 5,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    tabs: [
                                      Tab(
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.water_drop),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Glucosa',
                                              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Tab(
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.restaurant),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Carbohidratos',
                                              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: MediaQuery.of(context).size.height * 0.7,
                                  child: TabBarView(
                                    children: [
                                      SingleChildScrollView(
                                        padding: const EdgeInsets.only(bottom: 20),
                                        child: Card(
                                          elevation: 4,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: GlucoseForm(userId: currentUser.uid),
                                          ),
                                        ),
                                      ),
                                      SingleChildScrollView(
                                        padding: const EdgeInsets.only(bottom: 20),
                                        child: Card(
                                          elevation: 4,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: CarbsForm(userId: currentUser.uid),
                                          ),
                                        ),
                                      ),
                                    ],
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
            );
          },
        );
      },
    );
  }

  Widget _buildInfoCard({required String title, required String value, required String unit, required IconData icon, required Color color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(fontSize: 11, color: Colors.white.withOpacity(0.85))),
                Row(
                  children: [
                    Text(value, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(width: 2),
                    Text(unit, style: GoogleFonts.poppins(fontSize: 12, color: Colors.white.withOpacity(0.85))),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}