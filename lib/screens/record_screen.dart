import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';

class MedicationRecordScreen extends StatefulWidget {
  @override
  _MedicationRecordScreenState createState() => _MedicationRecordScreenState();
}

class _MedicationRecordScreenState extends State<MedicationRecordScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<MedicationRecord> medicationHistory = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchMedicationHistory();
  }

  Future<void> _fetchMedicationHistory() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = '';
      });

      final user = _auth.currentUser;
      if (user == null) {
        setState(() {
          errorMessage = 'User not logged in';
          isLoading = false;
        });
        return;
      }

      print('Fetching medication history for user: ${user.uid}');

      final userId = user.uid;
      final historyQuery =
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('medicationHistory')
              .orderBy(
                'timestamp',
                descending: false,
              ) // Changed to ascending for chart
              .limit(50) // Limit to last 50 records
              .get();

      print('Found ${historyQuery.docs.length} medication records');

      if (historyQuery.docs.isEmpty) {
        setState(() {
          medicationHistory = [];
          isLoading = false;
          errorMessage =
              'No medication records found. Take some medications first!';
        });
        return;
      }

      List<MedicationRecord> records = [];
      for (var doc in historyQuery.docs) {
        try {
          final data = doc.data();
          print('Processing record: $data');

          // Handle both Timestamp and null values
          DateTime recordTime;
          if (data['timestamp'] != null) {
            if (data['timestamp'] is Timestamp) {
              recordTime = (data['timestamp'] as Timestamp).toDate();
            } else {
              recordTime = DateTime.now(); // Fallback
            }
          } else {
            recordTime = DateTime.now(); // Fallback
          }

          records.add(
            MedicationRecord(
              medicationName: data['medicationName'] ?? 'Unknown Medication',
              status: data['status'] ?? 'Unknown',
              time: recordTime,
            ),
          );
        } catch (e) {
          print('Error processing record: $e');
        }
      }

      setState(() {
        medicationHistory = records;
        isLoading = false;
      });

      print('Successfully loaded ${medicationHistory.length} records');
    } catch (e) {
      print('Error fetching medication history: $e');
      setState(() {
        errorMessage = 'Error loading data: $e';
        isLoading = false;
      });
    }
  }

  // Generate chart data showing time taken for each medication
  List<FlSpot> _generateChartData() {
    if (medicationHistory.isEmpty) {
      return [];
    }

    List<FlSpot> chartData = [];

    // Filter only "Taken" medications for the chart
    List<MedicationRecord> takenMedications =
        medicationHistory.where((record) => record.status == 'Taken').toList();

    if (takenMedications.isEmpty) {
      return [];
    }

    for (int i = 0; i < takenMedications.length; i++) {
      MedicationRecord record = takenMedications[i];

      // Convert time to hours (decimal format for better chart display)
      double timeInHours = record.time.hour + (record.time.minute / 60.0);

      chartData.add(FlSpot(i.toDouble(), timeInHours));
    }

    print('Generated ${chartData.length} chart points for taken medications');
    return chartData;
  }

  // Generate adherence chart data (taken/not taken over time)
  List<FlSpot> _generateAdherenceChartData() {
    if (medicationHistory.isEmpty) {
      return [];
    }

    List<FlSpot> chartData = [];

    for (int i = 0; i < medicationHistory.length; i++) {
      MedicationRecord record = medicationHistory[i];

      // Convert status to y-value: 1 for taken, 0 for missed/not taken
      double yValue = record.status == 'Taken' ? 1.0 : 0.0;

      chartData.add(FlSpot(i.toDouble(), yValue));
    }

    print('Generated ${chartData.length} adherence chart points');
    return chartData;
  }

  // Get medication names for x-axis labels
  List<String> _getMedicationLabels() {
    List<MedicationRecord> takenMedications =
        medicationHistory.where((record) => record.status == 'Taken').toList();

    return takenMedications.map((record) => record.medicationName).toList();
  }

  // Get date labels for taken medications
  List<String> _getDateLabels() {
    List<MedicationRecord> takenMedications =
        medicationHistory.where((record) => record.status == 'Taken').toList();

    return takenMedications.map((record) {
      return '${record.time.day.toString().padLeft(2, '0')}/${record.time.month.toString().padLeft(2, '0')}';
    }).toList();
  }

  // Get date labels for adherence chart (all records)
  List<String> _getAdherenceDateLabels() {
    return medicationHistory.map((record) {
      return '${record.time.day.toString().padLeft(2, '0')}/${record.time.month.toString().padLeft(2, '0')}';
    }).toList();
  }

  // Convert decimal hours back to readable time format
  String _formatTimeFromHours(double hours) {
    int hour = hours.floor();
    int minute = ((hours - hour) * 60).round();

    // Handle 24-hour format
    if (hour >= 24) hour = 23;
    if (minute >= 60) minute = 59;

    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Medication Record"),
        backgroundColor: Color(0xFF8B4513),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _fetchMedicationHistory,
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Header with stats
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF8B4513).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'Medication Adherence Overview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B4513),
                    ),
                  ),
                  SizedBox(height: 8),
                  if (!isLoading && medicationHistory.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatCard(
                          'Total Records',
                          '${medicationHistory.length}',
                          Colors.blue,
                        ),
                        _buildStatCard(
                          'Taken',
                          '${medicationHistory.where((r) => r.status == 'Taken').length}',
                          Colors.green,
                        ),
                        _buildStatCard(
                          'Missed',
                          '${medicationHistory.where((r) => r.status == 'Missed').length}',
                          Colors.red,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 20),

            // Expanded scrollable area for charts and history
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Adherence Chart Section
                    Container(
                      height: 300,
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 2,
                            blurRadius: 5,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Medication Adherence Over Time',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF8B4513),
                            ),
                          ),
                          SizedBox(height: 16),
                          Expanded(child: _buildAdherenceChart()),
                        ],
                      ),
                    ),

                    SizedBox(height: 20),

                    // Time Chart Section
                    Container(
                      height: 300,
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 2,
                            blurRadius: 5,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Medication Time Taken',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF8B4513),
                            ),
                          ),
                          SizedBox(height: 16),
                          Expanded(child: _buildTimeChart()),
                        ],
                      ),
                    ),

                    SizedBox(height: 20),

                    // Recent History Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent History',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (!isLoading)
                          Text(
                            '${medicationHistory.length} records',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 12),

                    // Medication History List
                    Container(
                      height: 400, // Fixed height for the list
                      child: _buildHistoryList(),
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

  Widget _buildStatCard(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildAdherenceChart() {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF8B4513)),
            SizedBox(height: 16),
            Text('Loading adherence data...'),
          ],
        ),
      );
    }

    if (errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red),
            SizedBox(height: 16),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchMedicationHistory,
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (medicationHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medication, size: 64, color: Colors.grey.shade400),
            SizedBox(height: 16),
            Text(
              'No medication records yet',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
            SizedBox(height: 8),
            Text(
              'Start taking your medications to see adherence!',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    List<FlSpot> chartData = _generateAdherenceChartData();
    List<String> dateLabels = _getAdherenceDateLabels();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 0.5, // 0.5 intervals for taken/not taken
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey.shade300, strokeWidth: 1);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: Colors.grey.shade300, strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval:
                  medicationHistory.length > 10
                      ? (medicationHistory.length / 10).ceil().toDouble()
                      : 1,
              getTitlesWidget: (double value, TitleMeta meta) {
                int index = value.toInt();
                if (index >= 0 && index < dateLabels.length) {
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(
                      dateLabels[index],
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  );
                }
                return Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 0.5,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value == 0) {
                  return Text(
                    'Missed',
                    style: TextStyle(
                      color: Colors.red.shade600,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  );
                } else if (value == 1) {
                  return Text(
                    'Taken',
                    style: TextStyle(
                      color: Colors.green.shade600,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  );
                }
                return Text('');
              },
              reservedSize: 45,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.shade400, width: 1),
        ),
        minX: 0,
        maxX: chartData.isNotEmpty ? chartData.length.toDouble() - 1 : 1,
        minY: -0.1, // Slightly below 0 for better visualization
        maxY: 1.1, // Slightly above 1 for better visualization
        lineBarsData: [
          LineChartBarData(
            spots: chartData,
            isCurved: false, // Keep straight lines for binary data
            gradient: LinearGradient(
              colors: [
                Colors.red.withOpacity(0.8),
                Colors.green.withOpacity(0.8),
              ],
            ),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                // Color based on taken/missed status
                Color dotColor = spot.y == 1.0 ? Colors.green : Colors.red;

                return FlDotCirclePainter(
                  radius: 5,
                  color: dotColor,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Colors.green.withOpacity(0.1),
                  Colors.red.withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeChart() {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF8B4513)),
            SizedBox(height: 16),
            Text('Loading medication data...'),
          ],
        ),
      );
    }

    if (errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red),
            SizedBox(height: 16),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchMedicationHistory,
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (medicationHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medication, size: 64, color: Colors.grey.shade400),
            SizedBox(height: 16),
            Text(
              'No medication records yet',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
            SizedBox(height: 8),
            Text(
              'Start taking your medications to see the chart!',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    List<FlSpot> chartData = _generateChartData();
    List<String> dateLabels = _getDateLabels();

    if (chartData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule, size: 48, color: Colors.grey.shade400),
            SizedBox(height: 16),
            Text(
              'No taken medications to display',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            SizedBox(height: 8),
            Text(
              'Chart shows only medications that were taken',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 2, // Every 2 hours
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey.shade300, strokeWidth: 1);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: Colors.grey.shade300, strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 50,
              interval: 1,
              getTitlesWidget: (double value, TitleMeta meta) {
                int index = value.toInt();
                if (index >= 0 && index < dateLabels.length) {
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          dateLabels[index],
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          _getMedicationLabels()[index].length > 8
                              ? '${_getMedicationLabels()[index].substring(0, 8)}...'
                              : _getMedicationLabels()[index],
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 2, // Every 2 hours
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(
                  _formatTimeFromHours(value),
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                );
              },
              reservedSize: 45,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.shade400, width: 1),
        ),
        minX: 0,
        maxX: chartData.isNotEmpty ? chartData.length.toDouble() - 1 : 1,
        minY: 0, // Start from midnight
        maxY: 24, // End at midnight next day
        lineBarsData: [
          LineChartBarData(
            spots: chartData,
            isCurved: true,
            gradient: LinearGradient(
              colors: [
                Color(0xFF8B4513).withOpacity(0.8),
                Colors.blue.withOpacity(0.8),
              ],
            ),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                // Color code based on time of day
                Color dotColor;
                if (spot.y < 6) {
                  // Early morning (12 AM - 6 AM)
                  dotColor = Colors.purple;
                } else if (spot.y < 12) {
                  // Morning (6 AM - 12 PM)
                  dotColor = Colors.green;
                } else if (spot.y < 18) {
                  // Afternoon (12 PM - 6 PM)
                  dotColor = Colors.orange;
                } else {
                  // Evening (6 PM - 12 AM)
                  dotColor = Colors.red;
                }

                return FlDotCirclePainter(
                  radius: 4,
                  color: dotColor,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Color(0xFF8B4513).withOpacity(0.2),
                  Colors.blue.withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList() {
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: Color(0xFF8B4513)));
    }

    if (medicationHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey.shade400),
            SizedBox(height: 16),
            Text(
              'No medication history',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: medicationHistory.length,
      itemBuilder: (context, index) {
        final record =
            medicationHistory.reversed.toList()[index]; // Show newest first
        final isLast = index == medicationHistory.length - 1;

        return Container(
          margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color:
                  record.status == 'Taken'
                      ? Colors.green.shade200
                      : Colors.red.shade200,
              width: 1,
            ),
          ),
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color:
                    record.status == 'Taken'
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                record.status == 'Taken' ? Icons.check_circle : Icons.cancel,
                color:
                    record.status == 'Taken'
                        ? Colors.green.shade600
                        : Colors.red.shade600,
                size: 24,
              ),
            ),
            title: Text(
              record.medicationName,
              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
            ),
            subtitle: Text(
              '${record.time.day}/${record.time.month}/${record.time.year} at ${record.time.hour.toString().padLeft(2, '0')}:${record.time.minute.toString().padLeft(2, '0')}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            trailing: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color:
                    record.status == 'Taken'
                        ? Colors.green.shade600
                        : Colors.red.shade600,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                record.status,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Model for Medication Record
class MedicationRecord {
  final String medicationName;
  final String status;
  final DateTime time;

  MedicationRecord({
    required this.medicationName,
    required this.status,
    required this.time,
  });
}
