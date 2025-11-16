import 'package:flutter/material.dart';

class AppColors {
  static const primaryColor = Color(0xFF1E88E5); // Azul
  static const secondaryColor = Color(0xFF64B5F6); // Azul claro
  static const backgroundColor = Color(0xFFF5F5F5); // Fondo blanco
  static const textColor = Color(0xFF333333); // Texto oscuro
  static const screenBackgroundColor = Color(0xFFF1F5FE); // Color de fondo de pantallas
}

class AppStyles {
  static const roundedBorder = BorderRadius.all(Radius.circular(15));
  static const boxShadow = [
    BoxShadow(
      color: Colors.black12,
      blurRadius: 10,
      offset: Offset(0, 5),
    ),
  ];
}