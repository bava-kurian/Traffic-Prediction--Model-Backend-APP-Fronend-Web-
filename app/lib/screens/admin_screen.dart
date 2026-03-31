import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/traffic_models.dart';
import '../widgets/loading_overlay.dart';
import 'dart:async';
import 'dart:math';

class AdminScreen extends StatefulWidget {
  @override
  _AdminScreenState createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final ApiService _apiService = ApiService();
  List<SignalTiming> _signals = [];
  Timer? _fetchTimer;
  Timer? _localTimer;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchSignals();
    // Fetch from server every 10 seconds to sync
    _fetchTimer =
        Timer.periodic(Duration(seconds: 10), (timer) => _fetchSignals());
    // Update local countdown every 1 second
    _localTimer =
        Timer.periodic(Duration(seconds: 1), (timer) => _decrementCounts());
  }

  @override
  void dispose() {
    _fetchTimer?.cancel();
    _localTimer?.cancel();
    super.dispose();
  }

  void _decrementCounts() {
    if (_signals.isEmpty) return;

    bool needsSync = false;
    List<SignalTiming> updatedSignals = [];

    for (var signal in _signals) {
      int newDuration = signal.durationRemaining - 1;

      if (newDuration <= 0) {
        needsSync = true;
      }

      updatedSignals.add(SignalTiming(
          intersectionId: signal.intersectionId,
          currentState: signal.currentState,
          durationRemaining: max(0, newDuration),
          nextSwitch: signal.nextSwitch));
    }

    if (needsSync) {
      _fetchSignals(); // Sync with server for phase change
    } else {
      if (mounted) {
        setState(() {
          _signals = updatedSignals;
        });
      }
    }
  }

  Future<void> _fetchSignals() async {
    // Only show loading on initial fetch or empty list
    if (_signals.isEmpty) {
      if (mounted) setState(() => _isLoading = true);
    }
    try {
      final signals = await _apiService.getSignals();
      if (mounted) {
        setState(() {
          _signals = signals;
          _isLoading = false;
        });
      }
    } catch (e) {
      print(e);
      if (mounted) {
        setState(() => _isLoading = false);
        // Don't show snackbar on background sync errors to avoid spamming
        if (_signals.isEmpty) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Traffic Administrator')),
      body: LoadingOverlay(
        isLoading: _isLoading,
        message: 'Syncing Signals...',
        child: _signals.isEmpty
            ? Center(
                child: Text(
                "Waiting for signal data...",
                style: TextStyle(color: Colors.grey),
              ))
            : ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                itemCount: _signals.length,
                itemBuilder: (context, index) {
                  final signal = _signals[index];
                  final isGreen = signal.currentState == 'Green';
                  final isYellow = signal.currentState == 'Yellow';

                  Color stateColor = isGreen
                      ? Colors.green
                      : (isYellow ? Colors.orange : Colors.red);
                  Color stateBgColor = stateColor.withOpacity(0.1);

                  return Container(
                    margin: EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        )
                      ],
                    ),
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              signal.intersectionId,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: stateBgColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: stateColor,
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    signal.currentState.toUpperCase(),
                                    style: TextStyle(
                                      color: stateColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
                        SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '${signal.durationRemaining}',
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w800,
                                    color: stateColor,
                                    height: 1.0,
                                  ),
                                ),
                                Text(
                                  'seconds left',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                  ),
                                )
                              ],
                            )
                          ],
                        ),
                        SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(0xFFEFF6FF),
                                      foregroundColor: Color(0xFF3B82F6),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16))),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                        content: Text(
                                            'Override sent to ${signal.intersectionId}')));
                                  },
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.tune_rounded, size: 20),
                                      SizedBox(width: 4),
                                      Flexible(child: Text('Override', style: TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(0xFFFFFBEB),
                                      foregroundColor: Color(0xFFD97706),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16))),
                                  onPressed: () {
                                    _showAddAlertDialog(context, signal.intersectionId);
                                  },
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_alert_rounded, size: 20),
                                      SizedBox(width: 4),
                                      Flexible(child: Text('Add Alert', style: TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  void _showAddAlertDialog(BuildContext context, String intersectionId) {
    String selectedType = 'Accident';
    String selectedSeverity = 'Medium';
    int selectedDuration = 15;
    final List<String> types = ['Accident', 'Roadwork', 'Congestion', 'Event', 'Other'];
    final List<String> severities = ['Low', 'Medium', 'Critical'];
    final List<int> durations = [15, 30, 45, 60, 120];

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Add Alert - $intersectionId'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alert Type', style: TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButton<String>(
                      isExpanded: true,
                      value: selectedType,
                      items: types.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setDialogState(() {
                          selectedType = newValue!;
                        });
                      },
                    ),
                    SizedBox(height: 16),
                    Text('Severity', style: TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButton<String>(
                      isExpanded: true,
                      value: selectedSeverity,
                      items: severities.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setDialogState(() {
                          selectedSeverity = newValue!;
                        });
                      },
                    ),
                    SizedBox(height: 16),
                    Text('Duration (Minutes)', style: TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButton<int>(
                      isExpanded: true,
                      value: selectedDuration,
                      items: durations.map((int value) {
                        return DropdownMenuItem<int>(
                          value: value,
                          child: Text('$value min'),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setDialogState(() {
                          selectedDuration = newValue!;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: Text('Cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  child: Text('Send Alert'),
                  onPressed: () async {
                    Navigator.of(context).pop();
                    
                    // Extract direction from intersectionId (e.g. "North Approach" -> "North")
                    String direction = intersectionId.replaceAll(" Approach", "").trim();
                    if (!['North', 'East', 'South', 'West'].contains(direction)) {
                       direction = 'North'; // Fallback
                    }
                    
                    String message = '$selectedType reported at $intersectionId. Expect delays.';
                    
                    try {
                      await _apiService.addAlert(direction, selectedType, message, selectedSeverity, selectedDuration);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Alert sent successfully')),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to send alert: $e')),
                        );
                      }
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}
