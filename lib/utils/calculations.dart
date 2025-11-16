/// Calcula la dosis de insulina requerida basada en:
/// [carbs] - Carbohidratos consumidos en gramos
/// [currentGlucose] - Nivel actual de glucosa en mg/dL
/// [insulinRatio] - Ratio insulina/carbohidratos (g/u) – debe estar entre 5 y 25
/// [correctionFactor] - Factor de corrección (mg/dL que reduce 1 unidad)
/// [GlucoseObjective] - Nivel objetivo de glucosa (por defecto 100 mg/dL)
/// [maxDose] - Dosis máxima segura (por defecto 10 unidades)
///
/// Fórmula médica: (Carbs / insulinRatio) + ((CurrentGlucose - Target) / CorrectionFactor)
///
/// Lanza [ArgumentError] si los valores están fuera de rangos clínicos válidos.
/// Devuelve la dosis total redondeada (sin redondeo personalizado por defecto).
double calculateInsulinDose({
  required double carbs,
  required double currentGlucose,
  required double insulinRatio,
  required double correctionFactor,
  double GlucoseObjective = 100.0,
  double maxDose = 10.0,
}) {
  print('=== INICIO DEL CÁLCULO ===');
  print('Parámetros recibidos:');
  print('Carbs: $carbs');
  print('Current Glucose: $currentGlucose');
  print('Insulin Ratio: $insulinRatio');
  print('Correction Factor: $correctionFactor');
  print('Target Glucose: $GlucoseObjective');
  print('Max Dose: $maxDose');

  // Validaciones clínicas
  if (carbs <= 0) throw ArgumentError('Carbohidratos deben ser mayores a cero.');
  if (currentGlucose <= 20 || currentGlucose > 600) {
    throw ArgumentError('Glucosa fuera de rango seguro (20-600 mg/dL).');
  }
  if (insulinRatio < 5.0 || insulinRatio > 25.0) {
    throw ArgumentError('El ratio insulina/carbohidrato debe estar entre 5 y 25 g/u.');
  }
  if (correctionFactor <= 0) {
    throw ArgumentError('El factor de corrección debe ser mayor a cero.');
  }

  // Cálculo de insulina por carbohidratos
  final dosisCarbohidratos = carbs / insulinRatio;
  print('Dosis por carbohidratos: $dosisCarbohidratos');

  // Cálculo de corrección por glucosa
  final diferenciaGlucosa = currentGlucose - GlucoseObjective;
  final correccionGlucosa = diferenciaGlucosa / correctionFactor;
  print('Corrección por glucosa: $correccionGlucosa');

  // Total sin redondear
  final dosisTotal = dosisCarbohidratos + correccionGlucosa;
  final dosisFinal = dosisTotal.clamp(0.0, maxDose);
  print('Dosis final (con límite aplicado): $dosisFinal');
  print('=== FIN DEL CÁLCULO ===');

  return dosisFinal;
}

/// Extensión para redondear una dosis a la media unidad más cercana
extension RoundToHalf on double {
  double roundToHalf() {
    return (this * 2).roundToDouble() / 2;
  }
}
