import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/traffic_models.dart';
import '../widgets/loading_overlay.dart';
import 'dart:async';

class ObserverScreen extends StatefulWidget {
  @override
  _ObserverScreenState createState() => _ObserverScreenState();
}

class _ObserverScreenState extends State<ObserverScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  List<TrafficData> _trafficData = [];
  List<TrafficAlert> _alerts = [];
  Timer? _timer;
  late TabController _tabController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _refreshData();
    _timer = Timer.periodic(Duration(seconds: 10), (timer) => _refreshData());
  }

  Future<void> _refreshData() async {
    if (_trafficData.isEmpty && _alerts.isEmpty) {
      if (mounted) setState(() => _isLoading = true);
    }

    // Fetch Traffic Data
    try {
      final traffic = await _apiService.getTrafficData();
      if (mounted) {
        setState(() {
          _trafficData = traffic;
        });
      }
    } catch (e) {
      print('Traffic Fetch Error: $e');
    }

    // Fetch Alerts
    try {
      final alerts = await _apiService.getAlerts();
      if (mounted) {
        setState(() {
          _alerts = alerts;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Alerts Fetch Error: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Alerts Error: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ));
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Public Observer'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Color(0xFF1E3A8A),
          indicatorWeight: 3,
          labelColor: Color(0xFF1E3A8A),
          unselectedLabelColor: Colors.grey[500],
          labelStyle: TextStyle(fontWeight: FontWeight.bold),
          tabs: [
            Tab(icon: Icon(Icons.warning_amber_rounded), text: 'Alerts'),
            Tab(icon: Icon(Icons.bar_chart_rounded), text: 'Status'),
          ],
        ),
      ),
      body: LoadingOverlay(
        isLoading: _isLoading,
        message: 'Updating Dashboard...',
        child: TabBarView(
          controller: _tabController,
          children: [
            // Alerts Tab
            _alerts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded,
                            size: 60, color: Colors.grey.withOpacity(0.5)),
                        SizedBox(height: 16),
                        Text("No Active Alerts",
                            style: TextStyle(fontSize: 18, color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    itemCount: _alerts.length,
                    itemBuilder: (context, index) {
                      final alert = _alerts[index];
                      final isCritical = alert.severity == 'Critical';
                      final cardColor = isCritical ? Colors.red[50] : Colors.amber[50];
                      final iconColor = isCritical ? Colors.red : Colors.orange;

                      return Container(
                        margin: EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: iconColor.withOpacity(0.3)),
                        ),
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isCritical ? Icons.report_problem_rounded : Icons.warning_amber_rounded,
                                    color: iconColor,
                                    size: 24,
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    alert.type,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                      color: iconColor,
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Text(
                                    alert.severity.toUpperCase(),
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 10,
                                        letterSpacing: 0.5),
                                  ),
                                )
                              ],
                            ),
                            SizedBox(height: 16),
                            Text(
                              alert.message,
                              style: TextStyle(fontSize: 14, color: Colors.grey[800], height: 1.4),
                            ),
                            SizedBox(height: 12),
                            Text(
                              alert.timestamp.split('T').join(' '),
                              style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
            // Status Tab
            ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              itemCount: _trafficData.length,
              itemBuilder: (context, index) {
                final data = _trafficData[index];
                final congestionColor = _getColor(data.congestionLevel);
                
                return Container(
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      )
                    ],
                  ),
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: congestionColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.speed_rounded, color: congestionColor, size: 28),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.location,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
                            ),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.directions_car_rounded, size: 16, color: Colors.grey[400]),
                                    SizedBox(width: 4),
                                    Text('${data.vehicleCount}', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
                                  ],
                                ),
                                SizedBox(width: 16),
                                Row(
                                  children: [
                                    Icon(Icons.speed_rounded, size: 16, color: Colors.grey[400]),
                                    SizedBox(width: 4),
                                    Text('${data.avgSpeed} km/h', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: congestionColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          data.congestionLevel.toUpperCase(),
                          style: TextStyle(
                            color: congestionColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                            letterSpacing: 0.5
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Color _getColor(String level) {
    switch (level) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
