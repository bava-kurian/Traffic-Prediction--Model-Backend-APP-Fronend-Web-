import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/traffic_models.dart';
import '../widgets/loading_overlay.dart';

class PlannerScreen extends StatefulWidget {
  @override
  _PlannerScreenState createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  int _vehicles = 50;
  int _hour = 8;
  int _day = 1;
  int _dayOfWeek = 0;
  int _month = 1;
  bool _emergency = false;

  PredictionResponse? _prediction;
  bool _isLoading = false;
  
  String _selectedDirection = 'North';
  bool _isSyncing = false;

  Future<void> _predict() async {
    setState(() => _isLoading = true);
    try {
      final result = await _apiService.predict(
        _vehicles,
        _hour,
        _day,
        _dayOfWeek,
        _month,
        _emergency,
      );
      setState(() {
        _prediction = result;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showLogs() async {
    setState(() => _isLoading = true);
    try {
      final logs = await _apiService.getLogs();
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Prediction Logs'),
          content: Container(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final log = logs[logs.length - 1 - index]; // Show newest first
                return ListTile(
                  title: Text(log['timestamp'].toString().split('T')[0]),
                  subtitle: Text(
                    'In: ${log['input']['Vehicles']} cars -> Out: ${log['output']['signal_duration']}s',
                  ),
                  isThreeLine: true,
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load logs: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildTextField(String label, String initialValue, Function(String) onChanged) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[600]),
        filled: true,
        fillColor: Color(0xFFF1F5F9), // Slate 100
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      keyboardType: TextInputType.number,
      initialValue: initialValue,
      onChanged: onChanged,
    );
  }

  Widget _buildDropdown<T>(String label, T value, List<DropdownMenuItem<T>> items, Function(T?) onChanged) {
    return DropdownButtonFormField<T>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[600]),
        filled: true,
        fillColor: Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('City Planner'),
        actions: [
          IconButton(
            icon: Icon(Icons.history_rounded),
            onPressed: _showLogs,
            tooltip: 'View Logs',
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: _isLoading,
        message: 'Processing...',
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.all(24),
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Traffic Prediction Model',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      SizedBox(height: 24),
                      _buildTextField('Vehicle Count', '50', (val) => _vehicles = int.tryParse(val) ?? 0),
                      SizedBox(height: 16),
                      _buildTextField('Hour (0-23)', '8', (val) => _hour = int.tryParse(val) ?? 0),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField('Day', '1', (val) => _day = int.tryParse(val) ?? 1),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: _buildDropdown<int>(
                              'Month',
                              _month,
                              List.generate(12, (index) => DropdownMenuItem(value: index + 1, child: Text('${index + 1}'))),
                              (val) => setState(() => _month = val ?? 1),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      _buildDropdown<int>(
                        'Day of Week',
                        _dayOfWeek,
                        [
                          DropdownMenuItem(value: 0, child: Text('Monday')),
                          DropdownMenuItem(value: 1, child: Text('Tuesday')),
                          DropdownMenuItem(value: 2, child: Text('Wednesday')),
                          DropdownMenuItem(value: 3, child: Text('Thursday')),
                          DropdownMenuItem(value: 4, child: Text('Friday')),
                          DropdownMenuItem(value: 5, child: Text('Saturday')),
                          DropdownMenuItem(value: 6, child: Text('Sunday')),
                        ],
                        (val) => setState(() => _dayOfWeek = val ?? 0),
                      ),
                      SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: _emergency ? Colors.red.withOpacity(0.05) : Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _emergency ? Colors.red.withOpacity(0.3) : Colors.transparent,
                          )
                        ),
                        child: SwitchListTile(
                          title: Text(
                            'Emergency Vehicle Present?',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: _emergency ? Colors.red[700] : Color(0xFF1E293B),
                            ),
                          ),
                          activeColor: Colors.red,
                          value: _emergency,
                          onChanged: (val) => setState(() => _emergency = val),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF1E3A8A), // Indigo
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          onPressed: _predict,
                          child: Text(
                            'Run Prediction',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_prediction != null) ...[
                SizedBox(height: 24),
                Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)], // Blue 50 to Blue 100
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF3B82F6).withOpacity(0.15),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Color(0xFF3B82F6).withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.auto_graph_rounded, color: Color(0xFF2563EB)),
                          ),
                          SizedBox(width: 16),
                          Text(
                            'Prediction Results',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Predicted Vehicles', style: TextStyle(color: Color(0xFF1E40AF))),
                          Text(
                            '${_prediction!.predictedVehicleCount}',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                          )
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Signal Duration', style: TextStyle(color: Color(0xFF1E40AF))),
                          Text(
                            '${_prediction!.signalDuration}s',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF2563EB)),
                          )
                        ],
                      ),
                      if (_prediction!.emergencyOverride) ...[
                        SizedBox(height: 16),
                        Container(
                          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'EMERGENCY OVERRIDE ACTIVE',
                                style: TextStyle(
                                  color: Colors.red[700],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        )
                      ],
                      SizedBox(height: 24),
                      Divider(color: Colors.blue.withOpacity(0.2)),
                      SizedBox(height: 16),
                      Text(
                        'Apply to Signal Intersection',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedDirection,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.blue.withOpacity(0.2)),
                                ),
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                              items: ['North', 'East', 'South', 'West']
                                  .map((dir) => DropdownMenuItem(value: dir, child: Text(dir)))
                                  .toList(),
                              onChanged: (val) => setState(() => _selectedDirection = val!),
                            ),
                          ),
                          SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _isSyncing ? null : () async {
                              setState(() => _isSyncing = true);
                              try {
                                await _apiService.overrideSignal(_selectedDirection, _prediction!.signalDuration);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Successfully updated $_selectedDirection signal!')));
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update signal: $e')));
                              } finally {
                                if (mounted) setState(() => _isSyncing = false);
                              }
                            },
                            icon: _isSyncing 
                              ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue))
                              : Icon(Icons.send_rounded, size: 18),
                            label: Text('Add to Signal'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
