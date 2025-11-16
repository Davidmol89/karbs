import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart' as pws;  // Prefijo común 'pw' para widgets PDF
import 'package:screenshot/screenshot.dart';
import 'dart:typed_data';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  DateTime _selectedDate = DateTime.now();
  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 7)), 
    end: DateTime.now()
  );

  // Variables para controlar la vista individual de cada gráfico
  String _glucoseViewMode = 'diario';
  String _insulinViewMode = 'diario';

  // Variables para gráficas de glucosa
  List<FlSpot> _glucoseSpots = [];
  List<String> _glucoseLabels = [];
  double _minGlucose = 0;
  double _maxGlucose = 0;

  // Variables para gráficas de insulina
  List<FlSpot> _insulinSpots = [];
  List<String> _insulinLabels = [];
  double _minInsulin = 0;
  double _maxInsulin = 0;

  final ScreenshotController _glucoseController = ScreenshotController();
  final ScreenshotController _insulinController = ScreenshotController();

  @override
  void initState() {
    super.initState();
    _loadChartData();
  }
Future<Uint8List?> _captureChart(ScreenshotController controller) async {
  await Future.delayed(const Duration(milliseconds: 300));
  return await controller.capture();
}
  // Método para cargar datos de ambas gráficas con modos de vista independientes
  Future<void> _loadChartData() async {
    await _loadGlucoseData(_glucoseViewMode);
    await _loadInsulinData(_insulinViewMode);
  }

  // Método separado para cargar datos de glucosa
  Future<void> _loadGlucoseData(String viewMode) async {
    if (userId == null) return;

    DateTime startDate;
    DateTime endDate;

    if (viewMode == 'diario') {
      startDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
      endDate = startDate.add(const Duration(days: 1));
    } else {
      // Para vista mensual
      startDate = DateTime(_selectedDate.year, _selectedDate.month, 1);
      // Último día del mes
      final nextMonth = _selectedDate.month < 12 
          ? DateTime(_selectedDate.year, _selectedDate.month + 1, 1)
          : DateTime(_selectedDate.year + 1, 1, 1);
      endDate = nextMonth;
    }

    final glucoseQuery = await FirebaseFirestore.instance
        .collection('glucoseRecords')
        .where('userId', isEqualTo: userId)
        .where('dateTime', isGreaterThanOrEqualTo: startDate)
        .where('dateTime', isLessThan: endDate)
        .orderBy('dateTime')
        .get();

    List<FlSpot> glucose = [];
    List<String> glucoseLabels = [];
    double minGlucose = double.infinity;
    double maxGlucose = 0;

    if (viewMode == 'diario') {
      // Procesamiento para vista diaria
      for (int i = 0; i < glucoseQuery.docs.length; i++) {
        final val = glucoseQuery.docs[i]['value']?.toDouble() ?? 0.0;
        final time = glucoseQuery.docs[i]['dateTime'].toDate();
        glucose.add(FlSpot(i.toDouble(), val));
        glucoseLabels.add(DateFormat.Hm().format(time));
        
        if (val < minGlucose) minGlucose = val;
        if (val > maxGlucose) maxGlucose = val;
      }
    } else {
      // Procesamiento para vista mensual - agrupar por día
// Mostrar todos los registros individualmente por día
for (int i = 0; i < glucoseQuery.docs.length; i++) {
  final val = glucoseQuery.docs[i]['value']?.toDouble() ?? 0.0;
  final time = glucoseQuery.docs[i]['dateTime'].toDate();
  final day = time.day.toDouble();
  glucose.add(FlSpot(i.toDouble(), val));
  glucoseLabels.add('${time.day}/${time.month}');
  
  if (val < minGlucose) minGlucose = val;
  if (val > maxGlucose) maxGlucose = val;
}

    }
    
    // Manejo de casos con datos vacíos
    if (minGlucose == double.infinity) minGlucose = 0;
    
    // Agregar margen para mejor visualización
    minGlucose = (minGlucose * 0.9).clamp(0.0, double.infinity);
    maxGlucose = (maxGlucose * 1.1).clamp(1.0, double.infinity);

    setState(() {
      _glucoseSpots = glucose;
      _glucoseLabels = glucoseLabels;
      _minGlucose = minGlucose;
      _maxGlucose = maxGlucose;
      _glucoseViewMode = viewMode;
    });
  }

  // Método separado para cargar datos de insulina
  Future<void> _loadInsulinData(String viewMode) async {
    if (userId == null) return;

    DateTime startDate;
    DateTime endDate;

    if (viewMode == 'diario') {
      startDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
      endDate = startDate.add(const Duration(days: 1));
    } else {
      // Para vista mensual
      startDate = DateTime(_selectedDate.year, _selectedDate.month, 1);
      // Último día del mes
      final nextMonth = _selectedDate.month < 12 
          ? DateTime(_selectedDate.year, _selectedDate.month + 1, 1)
          : DateTime(_selectedDate.year + 1, 1, 1);
      endDate = nextMonth;
    }

    final insulinQuery = await FirebaseFirestore.instance
        .collection('carbsRecords') // ✅ aquí sí están los datos de insulina
        .where('userId', isEqualTo: userId)
        .where('dateTime', isGreaterThanOrEqualTo: startDate)
        .where('dateTime', isLessThan: endDate)
        .orderBy('dateTime')
        .get();

    List<FlSpot> insulin = [];
    List<String> insulinLabels = [];
    double minInsulin = double.infinity;
    double maxInsulin = 0;

    if (viewMode == 'diario') {
      // Procesamiento para vista diaria
      for (int i = 0; i < insulinQuery.docs.length; i++) {
        final val = insulinQuery.docs[i]['insulinDose']?.toDouble() ?? 0.0;
        final time = insulinQuery.docs[i]['dateTime'].toDate();
        insulin.add(FlSpot(i.toDouble(), val));
        insulinLabels.add(DateFormat.Hm().format(time));
        
        if (val < minInsulin) minInsulin = val;
        if (val > maxInsulin) maxInsulin = val;
      }
    } else {
      // Procesamiento para vista mensual - agrupar por día
      // Mostrar todos los registros individualmente por día
// Mostrar todos los registros individualmente por día
for (int i = 0; i < insulinQuery.docs.length; i++) {
  final val = insulinQuery.docs[i]['insulinDose']?.toDouble() ?? 0.0;
  final time = insulinQuery.docs[i]['dateTime'].toDate();
  final day = time.day.toDouble();
  insulin.add(FlSpot(i.toDouble(), val));
  insulinLabels.add('${time.day}/${time.month}');

  if (val < minInsulin) minInsulin = val;
  if (val > maxInsulin) maxInsulin = val;
}


    }
    
    // Manejo de casos con datos vacíos
    if (minInsulin == double.infinity) minInsulin = 0;
    
    // Agregar margen para mejor visualización
    minInsulin = (minInsulin * 0.9).clamp(0.0, double.infinity);
    maxInsulin = (maxInsulin * 1.1).clamp(1.0, double.infinity);

    setState(() {
      _insulinSpots = insulin;
      _insulinLabels = insulinLabels;
      _minInsulin = minInsulin;
      _maxInsulin = maxInsulin;
      _insulinViewMode = viewMode;
    });
  }

Future<void> _generateDailyPdf() async {
  final pdf = pw.Document();
  final now = DateTime.now();
  final formattedDate = DateFormat('yyyyMMdd').format(_selectedDate);
  final fileName = 'informe_diario_$formattedDate.pdf';
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');

  final startDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
  final endDate = startDate.add(const Duration(days: 1));

  final glucoseQuery = await FirebaseFirestore.instance
      .collection('glucoseRecords')
      .where('userId', isEqualTo: userId)
      .where('dateTime', isGreaterThanOrEqualTo: startDate)
      .where('dateTime', isLessThan: endDate)
      .orderBy('dateTime')
      .get();

  final insulinQuery = await FirebaseFirestore.instance
      .collection('carbsRecords')
      .where('userId', isEqualTo: userId)
      .where('dateTime', isGreaterThanOrEqualTo: startDate)
      .where('dateTime', isLessThan: endDate)
      .orderBy('dateTime')
      .get();

  final glucoseTableRows = glucoseQuery.docs.map((doc) {
    final data = doc.data();
    final time = (data['dateTime'] as Timestamp).toDate();
    return pw.TableRow(
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat.Hm().format(time))),
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['value']} mg/dL')),
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(data['notes'] ?? '')),
      ],
    );
  }).toList();

  final insulinTableRows = insulinQuery.docs.map((doc) {
    final data = doc.data();
    final time = (data['dateTime'] as Timestamp).toDate();
    return pw.TableRow(
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat.Hm().format(time))),
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['carbs']} g')),
        pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['insulinDose']} u')),
      ],
    );
  }).toList();

  // Capturar gráficos si hay datos
  Uint8List? glucoseImageBytes;
  Uint8List? insulinImageBytes;

  if (glucoseQuery.docs.isNotEmpty) {
    glucoseImageBytes = await _glucoseController.capture();
  }

  if (insulinQuery.docs.isNotEmpty) {
    insulinImageBytes = await _insulinController.capture();
  }

  final glucoseImage = glucoseImageBytes != null ? pw.MemoryImage(glucoseImageBytes) : null;
  final insulinImage = insulinImageBytes != null ? pw.MemoryImage(insulinImageBytes) : null;

  pdf.addPage(pw.MultiPage(
    pageFormat: pws.PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (pw.Context context) => [

      pw.Text('Informe Diario - ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 10),
      pw.Text('Total registros de glucosa: ${glucoseQuery.docs.length}'),
      pw.Text('Total registros de insulina: ${insulinQuery.docs.length}'),
      pw.SizedBox(height: 20),

      if (glucoseImage != null) ...[
        pw.Text('Gráfica de Glucosa', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        pw.Center(child: pw.Image(glucoseImage, height: 200)),
        pw.SizedBox(height: 20),
      ],

      if (insulinImage != null) ...[
        pw.Text('Gráfica de Insulina', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        pw.Center(child: pw.Image(insulinImage, height: 200)),
        pw.SizedBox(height: 20),
      ],

      pw.Text('Registros de Glucosa', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 5),
      glucoseTableRows.isNotEmpty
          ? pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: pws.PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Hora')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Valor')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Notas')),
                  ],
                ),
                ...glucoseTableRows,
              ],
            )
          : pw.Text('No hay registros de glucosa.'),
      pw.SizedBox(height: 20),

      pw.Text('Registros de Insulina', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 5),
      insulinTableRows.isNotEmpty
          ? pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: pws.PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Hora')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Carbohidratos')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Insulina')),
                  ],
                ),
                ...insulinTableRows,
              ],
            )
          : pw.Text('No hay registros de insulina.'),
      pw.SizedBox(height: 20),

      pw.Text('Generado el: ${DateFormat('dd/MM/yyyy HH:mm').format(now)}'),
    ],
  ));

  await file.writeAsBytes(await pdf.save());
  await OpenFile.open(file.path);
}


 Future<void> _generateMonthlyPdf() async {
  final pdf = pw.Document();
  final now = DateTime.now();
  final formattedMonth = DateFormat('yyyyMM').format(_selectedDate);
  final fileName = 'informe_mensual_$formattedMonth.pdf';
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');

  final startDate = DateTime(_selectedDate.year, _selectedDate.month, 1);
  final endDate = (_selectedDate.month < 12)
      ? DateTime(_selectedDate.year, _selectedDate.month + 1, 1)
      : DateTime(_selectedDate.year + 1, 1, 1);

  final glucoseQuery = await FirebaseFirestore.instance
      .collection('glucoseRecords')
      .where('userId', isEqualTo: userId)
      .where('dateTime', isGreaterThanOrEqualTo: startDate)
      .where('dateTime', isLessThan: endDate)
      .orderBy('dateTime')
      .get();

  final insulinQuery = await FirebaseFirestore.instance
      .collection('carbsRecords')
      .where('userId', isEqualTo: userId)
      .where('dateTime', isGreaterThanOrEqualTo: startDate)
      .where('dateTime', isLessThan: endDate)
      .orderBy('dateTime')
      .get();

  Map<String, List<Map<String, dynamic>>> dailyGlucose = {};
  for (var doc in glucoseQuery.docs) {
    final data = doc.data();
    final dt = (data['dateTime'] as Timestamp).toDate();
    final key = DateFormat('dd/MM/yyyy').format(dt);
    dailyGlucose.putIfAbsent(key, () => []).add(data);
  }

  Map<String, List<Map<String, dynamic>>> dailyInsulin = {};
  for (var doc in insulinQuery.docs) {
    final data = doc.data();
    final dt = (data['dateTime'] as Timestamp).toDate();
    final key = DateFormat('dd/MM/yyyy').format(dt);
    dailyInsulin.putIfAbsent(key, () => []).add(data);
  }

  pdf.addPage(pw.MultiPage(
    pageFormat: pws.PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (pw.Context context) => [
      pw.Text('Informe Mensual - ${DateFormat('MMMM yyyy', 'es').format(_selectedDate)}',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 10),
      pw.Text('Total registros de glucosa: ${glucoseQuery.docs.length}'),
      pw.Text('Total registros de insulina: ${insulinQuery.docs.length}'),
      pw.SizedBox(height: 20),

      for (var day in {...dailyGlucose.keys, ...dailyInsulin.keys}.toList()
        ..sort((a, b) => DateFormat('dd/MM/yyyy').parse(a).compareTo(DateFormat('dd/MM/yyyy').parse(b))))
        ...[
          pw.Text('Fecha: $day', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),

          if (dailyGlucose.containsKey(day)) ...[
            pw.Text('Registros de Glucosa:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: pws.PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Hora')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Valor')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Notas')),
                  ],
                ),
                ...dailyGlucose[day]!.map((data) {
                  final time = (data['dateTime'] as Timestamp).toDate();
                  return pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat.Hm().format(time))),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['value']} mg/dL')),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(data['notes'] ?? '')),
                    ],
                  );
                }).toList()
              ],
            ),
            pw.SizedBox(height: 10),
          ],

          if (dailyInsulin.containsKey(day)) ...[
            pw.Text('Registros de Insulina:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: pws.PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Hora')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Carbohidratos')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Insulina')),
                  ],
                ),
                ...dailyInsulin[day]!.map((data) {
                  final time = (data['dateTime'] as Timestamp).toDate();
                  return pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat.Hm().format(time))),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['carbs']} g')),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['insulinDose']} u')),
                    ],
                  );
                }).toList()
              ],
            ),
            pw.SizedBox(height: 20),
          ],
        ],

      pw.SizedBox(height: 20),
      pw.Text('Generado el: ${DateFormat('dd/MM/yyyy HH:mm').format(now)}'),
    ],
  ));

  await file.writeAsBytes(await pdf.save());
  await OpenFile.open(file.path);
}


Future<void> _generateCustomRangePdf() async {
  final DateTimeRange? picked = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2020),
    lastDate: DateTime.now(),
    initialDateRange: _dateRange,
  );

  if (picked == null) return;

  setState(() {
    _dateRange = picked;
  });

  final pdf = pw.Document();
  final now = DateTime.now();
  final startDate = picked.start;
  final endDate = picked.end.add(const Duration(days: 1));
  final rangeText = '${DateFormat('yyyyMMdd').format(picked.start)}_to_${DateFormat('yyyyMMdd').format(picked.end)}';
  final fileName = 'informe_rango_$rangeText.pdf';
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');

  final glucoseQuery = await FirebaseFirestore.instance
      .collection('glucoseRecords')
      .where('userId', isEqualTo: userId)
      .where('dateTime', isGreaterThanOrEqualTo: startDate)
      .where('dateTime', isLessThan: endDate)
      .orderBy('dateTime')
      .get();

  final insulinQuery = await FirebaseFirestore.instance
      .collection('carbsRecords')
      .where('userId', isEqualTo: userId)
      .where('dateTime', isGreaterThanOrEqualTo: startDate)
      .where('dateTime', isLessThan: endDate)
      .orderBy('dateTime')
      .get();

  // Agrupar por día
  Map<String, List<Map<String, dynamic>>> dailyGlucose = {};
  for (var doc in glucoseQuery.docs) {
    final data = doc.data();
    final dt = (data['dateTime'] as Timestamp).toDate();
    final key = DateFormat('dd/MM/yyyy').format(dt);
    dailyGlucose.putIfAbsent(key, () => []).add(data);
  }

  Map<String, List<Map<String, dynamic>>> dailyInsulin = {};
  for (var doc in insulinQuery.docs) {
    final data = doc.data();
    final dt = (data['dateTime'] as Timestamp).toDate();
    final key = DateFormat('dd/MM/yyyy').format(dt);
    dailyInsulin.putIfAbsent(key, () => []).add(data);
  }

  pdf.addPage(pw.MultiPage(
    pageFormat: pws.PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (pw.Context context) => [
      pw.Text(
        'Informe Personalizado - Período: ${DateFormat('dd/MM/yyyy').format(picked.start)} al ${DateFormat('dd/MM/yyyy').format(picked.end)}',
        style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 10),
      pw.Text('Días analizados: ${picked.duration.inDays + 1}'),
      pw.Text('Total registros de glucosa: ${glucoseQuery.docs.length}'),
      pw.Text('Total registros de insulina: ${insulinQuery.docs.length}'),
      pw.SizedBox(height: 20),

      for (var day in {...dailyGlucose.keys, ...dailyInsulin.keys}.toList()
        ..sort((a, b) => DateFormat('dd/MM/yyyy').parse(a).compareTo(DateFormat('dd/MM/yyyy').parse(b))))
        ...[
          pw.Text('Fecha: $day', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),

          if (dailyGlucose.containsKey(day)) ...[
            pw.Text('Registros de Glucosa:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: pws.PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Hora')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Valor')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Notas')),
                  ],
                ),
                ...dailyGlucose[day]!.map((data) {
                  final time = (data['dateTime'] as Timestamp).toDate();
                  return pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat.Hm().format(time))),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['value']} mg/dL')),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(data['notes'] ?? '')),
                    ],
                  );
                }).toList()
              ],
            ),
            pw.SizedBox(height: 10),
          ],

          if (dailyInsulin.containsKey(day)) ...[
            pw.Text('Registros de Insulina:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: pws.PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Hora')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Carbohidratos')),
                    pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Insulina')),
                  ],
                ),
                ...dailyInsulin[day]!.map((data) {
                  final time = (data['dateTime'] as Timestamp).toDate();
                  return pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(DateFormat.Hm().format(time))),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['carbs']} g')),
                      pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${data['insulinDose']} u')),
                    ],
                  );
                }).toList()
              ],
            ),
            pw.SizedBox(height: 20),
          ],
        ],

      pw.SizedBox(height: 20),
      pw.Text('Generado el: ${DateFormat('dd/MM/yyyy HH:mm').format(now)}'),
    ],
  ));

  await file.writeAsBytes(await pdf.save());
  await OpenFile.open(file.path);
}


  double _calculateAverage(List<double> values) {
    if (values.isEmpty) return 0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  double _calculateSum(List<double> values) {
    if (values.isEmpty) return 0;
    return values.reduce((a, b) => a + b);
  }

  Widget _buildChart({
    required String title,
    required List<FlSpot> spots,
    required List<String> labels,
    required Color color,
    required double minY,
    required double maxY,
    required String viewMode,
    required Function(String) onViewModeChanged,
  }) {
    if (spots.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    // Toggle Button for View Mode
                    TextButton.icon(
                      onPressed: () {
                        onViewModeChanged(viewMode == 'diario' ? 'mensual' : 'diario');
                      },
                      icon: Icon(
                        viewMode == 'diario' ? Icons.calendar_month : Icons.access_time,
                        color: color,
                      ),
                      label: Text(
                        viewMode == 'diario' ? 'Mes' : 'Dia',
                        style: TextStyle(color: color),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                const Center(child: Text("No hay datos para mostrar", style: TextStyle(color: Colors.grey))),
                const SizedBox(height: 40),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 3,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Row(
                    children: [
                      Text(
                        viewMode == 'diario' 
                          ? DateFormat('dd/MM/yyyy').format(_selectedDate)
                          : DateFormat('MMMM yyyy', 'es').format(_selectedDate),
                        style: TextStyle(fontWeight: FontWeight.bold, color: color),
                      ),
                      const SizedBox(width: 10),
                      // Toggle Button for View Mode
                      TextButton.icon(
                        onPressed: () {
                          onViewModeChanged(viewMode == 'diario' ? 'mensual' : 'diario');
                        },
                        icon: Icon(
                          viewMode == 'diario' ? Icons.calendar_month : Icons.access_time,
                          color: color,
                        ),
                        label: Text(
                          viewMode == 'diario' ? 'Mes' : 'Dia',
                          style: TextStyle(color: color),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 250,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    // Ancho mínimo para garantizar scroll en gráficas con muchos datos
                    width: spots.length > 8 ? spots.length * 40.0 : MediaQuery.of(context).size.width - 60,
                    padding: const EdgeInsets.only(right: 16, left: 8, top: 8, bottom: 8),
child: Screenshot(
  controller: title == "Niveles de Glucosa" ? _glucoseController : _insulinController,
  child: LineChart(
                      LineChartData(
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            color: color,
                            barWidth: 3,
                            dotData: FlDotData(show: spots.length < 15),
                            belowBarData: BarAreaData(
                              show: true,
                              color: color.withOpacity(0.1),
                            ),
                          ),
                        ],
                        minY: minY,
                        maxY: maxY,
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            axisNameWidget: Text(
                              viewMode == 'diario' 
                                ? title == "Niveles de Glucosa" ? 'mg/dL' : 'Unidades'
                                : title == "Niveles de Glucosa" ? 'Promedio mg/dL' : 'Total Unidades',
                              style: TextStyle(color: color),
                            ),
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                            ),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            axisNameWidget: Text(
                              viewMode == 'diario' ? 'Hora' : 'Día del mes',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index >= 0 && index < labels.length) {
                                  return SideTitleWidget(
                                    meta: meta,
                                    angle: viewMode == 'diario' ? 0 : 0, // Ajuste para mejor legibilidad
                                    space: 8,
                                    child: Text(
                                      labels[index], 
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                              reservedSize: 30,
                            ),
                          ),
                        ),
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (value) {
                            return FlLine(
                              color: Colors.grey.withOpacity(0.3),
                              strokeWidth: 1,
                            );
                          },
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade300),
                            left: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                      ),
                    ),

                    ),

                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Resumen de datos
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        title == "Niveles de Glucosa" ? "Promedio" : "Total",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        title == "Niveles de Glucosa"
                            ? "${_calculateAverage(spots.map((s) => s.y).toList()).toStringAsFixed(1)} mg/dL"
                            : "${_calculateSum(spots.map((s) => s.y).toList()).toStringAsFixed(1)} u",
                        style: TextStyle(color: color, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        // Recargar los datos con la nueva fecha seleccionada
        _loadGlucoseData(_glucoseViewMode);
        _loadInsulinData(_insulinViewMode);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
                automaticallyImplyLeading: false,

        title: const Text('Reportes y Estadísticas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () => _selectDate(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadChartData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Resumen de registros',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildChart(
                title: "Niveles de Glucosa",
                spots: _glucoseSpots,
                labels: _glucoseLabels,
                color: Colors.blue,
                minY: _minGlucose,
                maxY: _maxGlucose,
                viewMode: _glucoseViewMode,
                onViewModeChanged: (mode) => _loadGlucoseData(mode),
              ),
              _buildChart(
                title: "Dosis de Insulina",
                spots: _insulinSpots,
                labels: _insulinLabels,
                color: Colors.green,
                minY: _minInsulin,
                maxY: _maxInsulin,
                viewMode: _insulinViewMode,
                onViewModeChanged: (mode) => _loadInsulinData(mode),
              ),
              const SizedBox(height: 20),
              const Text(
                'Generar Informes',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildReportButton(
                title: 'Informe Diario',
                icon: Icons.today,
                onPressed: _generateDailyPdf,
                color: Colors.blue,
              ),
              const SizedBox(height: 12),
              _buildReportButton(
                title: 'Informe Mensual',
                icon: Icons.calendar_month,
                onPressed: _generateMonthlyPdf,
                color: Colors.green,
              ),
              const SizedBox(height: 12),
              _buildReportButton(
                title: 'Informe Personalizado',
                icon: Icons.date_range,
                onPressed: _generateCustomRangePdf,
                color: Colors.purple,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportButton({
    required String title,
    required IconData icon,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(icon, color: Colors.white),
        label: Text(title),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}