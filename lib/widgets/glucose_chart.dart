import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/glucose_record.dart';

class GlucoseChart extends StatefulWidget {
  final String userId;

  const GlucoseChart({super.key, required this.userId});

  @override
  State<GlucoseChart> createState() => _GlucoseChartState();
}

class _GlucoseChartState extends State<GlucoseChart> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(widget.userId).snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const Center(child: Text('Por favor, define tus límites de glucosa.'));
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
        final hypoLimit = (userData?['hypoglycemiaLimit'] ?? 70.0).toDouble();
        final hyperLimit = (userData?['hyperglycemiaLimit'] ?? 180.0).toDouble();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('glucoseRecords')
              .where('userId', isEqualTo: widget.userId)
              .orderBy('dateTime')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No hay registros de glucosa.'));
            }

            final records = snapshot.data!.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return GlucoseRecord(
                value: (data['value'] as num).toDouble(),
                dateTime: (data['dateTime'] as Timestamp).toDate(),
              );
            }).toList();

            records.sort((a, b) => a.dateTime.compareTo(b.dateTime));

            final spots = records.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value.value);
            }).toList();

            final labels = records.map((r) => DateFormat.Hm().format(r.dateTime)).toList();
            final barColors = records.map((r) {
              if (r.value < hypoLimit) return Colors.red;
              if (r.value > hyperLimit) return Colors.orange;
              return Colors.blue;
            }).toList();

            _scrollToEnd();

            final lastValue = records.last.value;
            final isHypo = lastValue < hypoLimit;
            final isHyper = lastValue > hyperLimit;

            String trend = 'Estable';
            if (records.length > 1) {
              final prev = records[records.length - 2].value;
              trend = lastValue > prev ? 'Subiendo' : lastValue < prev ? 'Bajando' : 'Estable';
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isHypo)
                  const Text('⚠️ Nivel de glucosa BAJO (Hipoglucemia)', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                if (isHyper)
                  const Text('⚠️ Nivel de glucosa ALTO (Hiperglucemia)', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 250,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    controller: _scrollController,
                    child: Container(
                      width: spots.length > 8 ? spots.length * 40.0 : MediaQuery.of(context).size.width - 40,
                      padding: const EdgeInsets.only(right: 16, left: 8),
                      child: LineChart(
                        LineChartData(
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              barWidth: 3,
                              belowBarData: BarAreaData(
                                show: true,
                                color: Colors.blue.withOpacity(0.1),
                              ),
                              dotData: FlDotData(
                                show: true,
                                getDotPainter: (spot, _, __, ___) {
                                  final index = spot.x.toInt();
                                  final color = barColors[index];
                                  return FlDotCirclePainter(
                                    radius: 4,
                                    color: color,
                                    strokeColor: Colors.white,
                                  );
                                },
                              ),
                              color: Colors.transparent,
                            ),
                          ],
                          lineTouchData: LineTouchData(
  enabled: true,
  touchTooltipData: LineTouchTooltipData(
    tooltipRoundedRadius: 8,
    fitInsideHorizontally: true,
    fitInsideVertically: true,
    getTooltipItems: (List<LineBarSpot> touchedSpots) {
      return touchedSpots.map((spot) {
        final value = spot.y.toStringAsFixed(1);
        return LineTooltipItem(
          '$value mg/dL',
          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        );
      }).toList();
    },
  ),
),

                          minY: 0,
                          maxY: (records.map((r) => r.value).reduce((a, b) => a > b ? a : b) * 1.2).clamp(100, 300),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                              axisNameWidget: const Text('mg/dL'),
                            ),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              axisNameWidget: const Text('Hora'),
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 35,
                                getTitlesWidget: (value, meta) {
                                  final index = value.toInt();
                                  if (index >= 0 && index < labels.length) {
                                    return SideTitleWidget(
                                    meta: meta,
                                      angle: -1.57, // vertical
                                      child: Text(labels[index], style: const TextStyle(fontSize: 10)),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                          ),
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: Colors.grey.withOpacity(0.2),
                              strokeWidth: 1,
                            ),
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
                const SizedBox(height: 10),
                Center(
                  child: Column(
                    children: [
                      Text('Tendencia: $trend', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 6),
                      Text('Fecha: ${DateFormat('dd/MM/yyyy').format(records.last.dateTime)}',
                          style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _colorDot(Colors.blue),
                    const SizedBox(width: 4),
                    const Text('Estable', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 16),
                    _colorDot(Colors.orange),
                    const SizedBox(width: 4),
                    const Text('Hiperglucemia', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 16),
                    _colorDot(Colors.red),
                    const SizedBox(width: 4),
                    const Text('Hipoglucemia', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _colorDot(Color color) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
