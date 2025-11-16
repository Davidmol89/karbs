import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user.dart' as app_user;
import 'package:flutter/material.dart';

class AuthService extends ChangeNotifier {
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  auth.User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  auth.User? get currentUser => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Stream<auth.User?> get authState => _auth.authStateChanges();

  AuthService() {
    _auth.authStateChanges().listen((auth.User? user) {
      _user = user;
      notifyListeners();
    });
  }

  // Mantener sesión activa incluso si la app se cierra
  Future<void> keepUserLoggedIn() async {
    await _auth.setPersistence(auth.Persistence.LOCAL);
  }

  // Convertir Firebase User a nuestro modelo User
  app_user.User? _userFromFirebase(auth.User? user) {
    if (user == null) return null;
    return app_user.User(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName,
      role: 'user', // solo valor inicial, el definitivo lo maneja Firestore
    );
  }

  // Stream de cambios en el estado de autenticación
  Stream<app_user.User?> get user {
    return _auth.authStateChanges().map(_userFromFirebase);
  }

  // Recuperación de contraseña
  Future<void> resetPassword(String email) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _auth.sendPasswordResetEmail(email: email);
    } on auth.FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _errorMessage = 'Error desconocido: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Cerrar sesión manualmente
  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Iniciar sesión con Google
  Future<void> signInWithGoogle() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _errorMessage = 'El inicio de sesión con Google fue cancelado';
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final auth.AuthCredential credential = auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final auth.UserCredential result = await _auth.signInWithCredential(credential);
      if (result.user != null) {
        await _loadUserData(result.user!);
        await _createOrUpdateUserInFirestore(result.user!);
      }
    } on auth.FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _errorMessage = 'Error desconocido: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _auth.signOut();
      await _googleSignIn.signOut();
      _user = null;
    } catch (e) {
      _errorMessage = 'Error al cerrar sesión: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

 Future<void> login(String email, String password) async {
  try {
    if (email.isEmpty || password.isEmpty) {
      throw AuthException('Por favor, complete todos los campos.');
    }

    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = result.user;

    if (user != null) {
      await user.reload(); // Asegura que el estado del correo esté actualizado

      if (!user.emailVerified) {
        await _auth.signOut();
        throw AuthException('Debes verificar tu correo antes de iniciar sesión.');
      }

      // Verificar si el usuario ya tiene documento en Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        await _firestore.collection('users').doc(user.uid).set({
          'email': email,
          'role': email == 'admin@karbs.com' ? 'admin' : 'user',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }

    notifyListeners();
  } on auth.FirebaseAuthException catch (e) {
    if (e.code == 'user-not-found') {
      throw AuthException('Usuario no encontrado.');
    } else if (e.code == 'wrong-password') {
      throw AuthException('Contraseña incorrecta.');
    } else {
      throw AuthException('Error al iniciar sesión: ${e.message}');
    }
  } catch (e) {
    throw AuthException('Error desconocido: $e');
  }
}


  // Notificar cambios
  void notify() {
    notifyListeners();
  }

  // Actualizar perfil del usuario
  Future<void> updateProfile(String name, String email) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      if (name.isNotEmpty) {
        await _user!.updateDisplayName(name);
      }

      if (email.isNotEmpty && email != _user!.email) {
        await _user!.updateEmail(email);
      }

      await _createOrUpdateUserInFirestore(_user!);
    } on auth.FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _errorMessage = 'Error al actualizar el perfil: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Registro con email y contraseña
  Future<void> register(String email, String password, String confirmPassword, String name) async {
    try {
      if (email.isEmpty || password.isEmpty || name.isEmpty || confirmPassword.isEmpty) {
        throw AuthException('Por favor, complete todos los campos.');
      }
      if (password != confirmPassword) {
        throw AuthException('Las contraseñas no coinciden.');
      }
      if (password.length < 8) {
        throw AuthException('La contraseña debe tener al menos 8 caracteres.');
      }
      if (!password.contains(RegExp(r'[A-Z]'))) {
        throw AuthException('La contraseña debe contener al menos una letra mayúscula.');
      }
      if (!password.contains(RegExp(r'[0-9]'))) {
        throw AuthException('La contraseña debe contener al menos un número.');
      }

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await userCredential.user?.sendEmailVerification();

      await _firestore.collection('users').doc(userCredential.user?.uid).set({
        'email': email,
        'name': name,
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
        'isEmailVerified': false,
      });

      notifyListeners();
    } on auth.FirebaseAuthException catch (e) {
      throw _handleFirebaseAuthError(e);
    }
  }

  // Verificación de rol de administrador
  Future<bool> isAdmin(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return userDoc.data()?['role'] == 'admin';
    } catch (e) {
      return false;
    }
  }

  // Obtener el rol del usuario actual
  Future<String> getUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return 'user';
    
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    return userDoc.data()?['role'] ?? 'user';
  }

  Future<void> _loadUserData(auth.User user) async {
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final userData = doc.data()!;
        _user = user;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Error al cargar los datos del usuario: $e';
    }
  }

 Future<void> _createOrUpdateUserInFirestore(auth.User user) async {
  try {
    // Obtener documento actual
    final doc = await _firestore.collection('users').doc(user.uid).get();

    final existingData = doc.data() ?? {};

    final userData = {
      'uid': user.uid,
      'email': user.email,
      'name': user.displayName ?? '',
      'photoUrl': user.photoURL,
      'lastLogin': FieldValue.serverTimestamp(),
      'createdAt': existingData['createdAt'] ?? FieldValue.serverTimestamp(),
      'isEmailVerified': user.emailVerified,
      'role': existingData['role'] == 'admin' ? 'admin' : 'user',
      'hypoglycemiaLimit': existingData['hypoglycemiaLimit'] ?? 70.0,
      'hyperglycemiaLimit': existingData['hyperglycemiaLimit'] ?? 180.0,
      'lastName': existingData['lastName'] ?? '',
      'country': existingData['country'] ?? '',
      'birthDate': existingData['birthDate'],
      'consentTerms': existingData['consentTerms'] ?? false,
      'consentPrivacy': existingData['consentPrivacy'] ?? false,
      'consentkarbs2': existingData['consentkarbs2'] ?? false,
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('users').doc(user.uid).set(
      userData,
      SetOptions(merge: true),
    );
  } catch (e) {
    _errorMessage = 'Error al crear/actualizar usuario en Firestore: $e';
  }
}

  void _handleAuthError(auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        _errorMessage = 'No se encontró usuario con ese correo electrónico';
        break;
      case 'wrong-password':
        _errorMessage = 'Contraseña incorrecta';
        break;
      case 'invalid-email':
        _errorMessage = 'Correo electrónico inválido';
        break;
      case 'user-disabled':
        _errorMessage = 'Usuario deshabilitado';
        break;
      case 'email-already-in-use':
        _errorMessage = 'El correo electrónico ya está en uso';
        break;
      case 'weak-password':
        _errorMessage = 'La contraseña es demasiado débil';
        break;
      case 'operation-not-allowed':
        _errorMessage = 'Operación no permitida';
        break;
      case 'network-request-failed':
        _errorMessage = 'Error de conexión a internet';
        break;
      default:
        _errorMessage = 'Error de autenticación: ${e.message}';
    }
  }

  // Enviar correo de recuperación de contraseña
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _auth.sendPasswordResetEmail(email: email);
    } on auth.FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _errorMessage = 'Error al enviar el correo de recuperación: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

AuthException _handleFirebaseAuthError(auth.FirebaseAuthException e) {
  switch (e.code) {
    case 'weak-password':
      return AuthException('La contraseña es demasiado débil.');
    case 'email-already-in-use':
      return AuthException('Este correo ya está registrado.');
    case 'invalid-email':
      return AuthException('El correo electrónico no es válido.');
    case 'operation-not-allowed':
      return AuthException('Operación no permitida.');
    case 'user-disabled':
      return AuthException('Esta cuenta ha sido deshabilitada.');
    case 'user-not-found':
      return AuthException('No existe una cuenta con este correo.');
    case 'wrong-password':
      return AuthException('Contraseña incorrecta.');
    default:
      return AuthException('Error de autenticación: ${e.message}');
  }
}
