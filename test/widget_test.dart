import 'package:flutter_test/flutter_test.dart';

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

void main() {
  group('Calculadora de Insulina - Tests', () {
    
    // Tests de casos válidos básicos
    group('Casos válidos', () {
      test('Cálculo básico sin corrección necesaria', () {
        final result = calculateInsulinDose(
          carbs: 60.0,
          currentGlucose: 100.0, // Igual al objetivo
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        );
        
        // 60/15 + (100-100)/50 = 4.0 + 0 = 4.0
        expect(result, equals(4.0));
      });

      test('Cálculo con corrección hacia abajo (glucosa alta)', () {
        final result = calculateInsulinDose(
          carbs: 45.0,
          currentGlucose: 180.0,
          insulinRatio: 15.0,
          correctionFactor: 40.0,
          GlucoseObjective: 120.0,
        );
        
        // 45/15 + (180-120)/40 = 3.0 + 1.5 = 4.5
        expect(result, equals(4.5));
      });

      test('Cálculo con corrección hacia arriba (glucosa baja)', () {
        final result = calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 80.0,
          insulinRatio: 10.0,
          correctionFactor: 30.0,
          GlucoseObjective: 100.0,
        );
        
        // 30/10 + (80-100)/30 = 3.0 + (-0.667) = 2.333...
        expect(result, closeTo(2.333, 0.01));
      });

      test('Resultado negativo debe ser clampeado a 0', () {
        final result = calculateInsulinDose(
          carbs: 15.0,
          currentGlucose: 60.0, // Muy baja
          insulinRatio: 15.0,
          correctionFactor: 20.0,
          GlucoseObjective: 100.0,
        );
        
        // 15/15 + (60-100)/20 = 1.0 + (-2.0) = -1.0 -> clamped to 0
        expect(result, equals(0.0));
      });

      test('Dosis que excede el máximo debe ser clampeada', () {
        final result = calculateInsulinDose(
          carbs: 100.0,
          currentGlucose: 300.0,
          insulinRatio: 8.0,
          correctionFactor: 30.0,
          GlucoseObjective: 100.0,
          maxDose: 8.0,
        );
        
        // 100/8 + (300-100)/30 = 12.5 + 6.67 = 19.17 -> clamped to 8.0
        expect(result, equals(8.0));
      });

      test('Parámetros personalizados funcionan correctamente', () {
        final result = calculateInsulinDose(
          carbs: 40.0,
          currentGlucose: 140.0,
          insulinRatio: 20.0,
          correctionFactor: 25.0,
          GlucoseObjective: 90.0,
          maxDose: 15.0,
        );
        
        // 40/20 + (140-90)/25 = 2.0 + 2.0 = 4.0
        expect(result, equals(4.0));
      });
    });

    // Tests de validaciones
    group('Validaciones de entrada', () {
      test('Carbohidratos <= 0 lanza ArgumentError', () {
        expect(() => calculateInsulinDose(
          carbs: 0.0,
          currentGlucose: 120.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        ), throwsA(isA<ArgumentError>().having(
          (e) => e.message, 
          'message', 
          contains('Carbohidratos deben ser mayores a cero')
        )));

        expect(() => calculateInsulinDose(
          carbs: -5.0,
          currentGlucose: 120.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        ), throwsA(isA<ArgumentError>()));
      });

      test('Glucosa fuera de rango seguro lanza ArgumentError', () {
        // Glucosa muy baja
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 20.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        ), throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('Glucosa fuera de rango seguro')
        )));

        // Glucosa muy alta
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 601.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        ), throwsA(isA<ArgumentError>()));

        // Borde inferior válido
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 21.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        ), returnsNormally);

        // Borde superior válido
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 600.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
        ), returnsNormally);
      });

      test('Ratio insulina/carbohidrato fuera de rango lanza ArgumentError', () {
        // Muy bajo
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 120.0,
          insulinRatio: 4.0,
          correctionFactor: 50.0,
        ), throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('ratio insulina/carbohidrato debe estar entre 5 y 25')
        )));

        // Muy alto
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 120.0,
          insulinRatio: 26.0,
          correctionFactor: 50.0,
        ), throwsA(isA<ArgumentError>()));

        // Bordes válidos
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 120.0,
          insulinRatio: 5.0,
          correctionFactor: 50.0,
        ), returnsNormally);

        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 120.0,
          insulinRatio: 25.0,
          correctionFactor: 50.0,
        ), returnsNormally);
      });

      test('Factor de corrección <= 0 lanza ArgumentError', () {
        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 120.0,
          insulinRatio: 15.0,
          correctionFactor: 0.0,
        ), throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('factor de corrección debe ser mayor a cero')
        )));

        expect(() => calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 120.0,
          insulinRatio: 15.0,
          correctionFactor: -10.0,
        ), throwsA(isA<ArgumentError>()));
      });
    });

    // Tests de edge cases
    group('Casos extremos', () {
      test('Valores mínimos válidos', () {
        final result = calculateInsulinDose(
          carbs: 0.1, // Mínimo positivo
          currentGlucose: 21.0, // Mínimo válido
          insulinRatio: 5.0, // Mínimo válido
          correctionFactor: 0.1, // Mínimo positivo
        );
        
        expect(result, isA<double>());
        expect(result, isNonNegative);
      });

      test('Valores máximos válidos', () {
        final result = calculateInsulinDose(
          carbs: 200.0,
          currentGlucose: 600.0, // Máximo válido
          insulinRatio: 25.0, // Máximo válido
          correctionFactor: 100.0,
          maxDose: 50.0,
        );
        
        expect(result, isA<double>());
        expect(result, lessThanOrEqualTo(50.0));
      });

      test('Glucosa exactamente en objetivo', () {
        final result = calculateInsulinDose(
          carbs: 30.0,
          currentGlucose: 100.0,
          insulinRatio: 15.0,
          correctionFactor: 50.0,
          GlucoseObjective: 100.0,
        );
        
        // Solo dosis por carbohidratos: 30/15 = 2.0
        expect(result, equals(2.0));
      });

      test('Sin carbohidratos pero con corrección necesaria', () {
        final result = calculateInsulinDose(
          carbs: 0.1, // Mínimo para evitar error
          currentGlucose: 200.0,
          insulinRatio: 15.0,
          correctionFactor: 40.0,
          GlucoseObjective: 100.0,
        );
        
        // 0.1/15 + (200-100)/40 = 0.0067 + 2.5 = 2.5067
        expect(result, closeTo(2.507, 0.01));
      });
    });

    // Tests de precisión numérica
    group('Precisión numérica', () {
      test('Cálculos con decimales precisos', () {
        final result = calculateInsulinDose(
          carbs: 37.5,
          currentGlucose: 157.3,
          insulinRatio: 12.5,
          correctionFactor: 35.7,
          GlucoseObjective: 95.2,
        );
        
        // 37.5/12.5 + (157.3-95.2)/35.7 = 3.0 + 1.74... ≈ 4.74
        expect(result, closeTo(4.74, 0.01));
      });

      test('Resultado muy pequeño no negativo', () {
        final result = calculateInsulinDose(
          carbs: 5.0,
          currentGlucose: 95.0,
          insulinRatio: 25.0,
          correctionFactor: 50.0,
          GlucoseObjective: 100.0,
        );
        
        // 5/25 + (95-100)/50 = 0.2 + (-0.1) = 0.1
        expect(result, equals(0.1));
      });
    });
  });

  // Tests para la extensión RoundToHalf
  group('Extensión RoundToHalf', () {
    test('Redondea correctamente a medias unidades', () {
      expect(1.2.roundToHalf(), equals(1.0));
      expect(1.3.roundToHalf(), equals(1.5));
      expect(1.7.roundToHalf(), equals(1.5));
      expect(1.8.roundToHalf(), equals(2.0));
      expect(2.25.roundToHalf(), equals(2.5));
      expect(2.75.roundToHalf(), equals(3.0));
    });

    test('Valores exactos no cambian', () {
      expect(1.0.roundToHalf(), equals(1.0));
      expect(1.5.roundToHalf(), equals(1.5));
      expect(2.0.roundToHalf(), equals(2.0));
    });

    test('Valores negativos se redondean correctamente', () {
      expect((-1.2).roundToHalf(), equals(-1.0));
      expect((-1.3).roundToHalf(), equals(-1.5));
      expect((-1.7).roundToHalf(), equals(-1.5));
    });

    test('Cero permanece como cero', () {
      expect(0.0.roundToHalf(), equals(0.0));
      expect(0.1.roundToHalf(), equals(0.0));
      expect(0.3.roundToHalf(), equals(0.5));
    });
  });

  // Test de integración con redondeo
  group('Integración con redondeo', () {
    test('Cálculo completo con redondeo a media unidad', () {
      final result = calculateInsulinDose(
        carbs: 43.0,
        currentGlucose: 165.0,
        insulinRatio: 12.0,
        correctionFactor: 45.0,
        GlucoseObjective: 110.0,
      );
      
      final roundedResult = result.roundToHalf();
      
      // 43/12 + (165-110)/45 = 3.583 + 1.222 = 4.805 -> rounded to 5.0
      expect(roundedResult, equals(5.0));
    });
  });
}