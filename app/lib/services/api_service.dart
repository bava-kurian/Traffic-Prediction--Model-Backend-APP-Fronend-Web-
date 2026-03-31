import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/traffic_models.dart';

class ApiService {
  // IMPORTANT: For Android Emulator and Physical Device, use your computer's IP
  // This allows the emulator to connect to the host machine's network interface
  static const String baseUrl = '#';

  Future<List<TrafficData>> getTrafficData() async {
    final url = Uri.parse('$baseUrl/traffic/current');
    print('Calling API: $url');
    try {
      final response = await http.get(url);
      print('Response (${response.statusCode}): ${response.body}');
      if (response.statusCode == 200) {
        Iterable l = json.decode(response.body);
        return List<TrafficData>.from(
            l.map((model) => TrafficData.fromJson(model)));
      } else {
        throw Exception('Failed to load traffic data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling API: $e');
      rethrow;
    }
  }

  Future<List<SignalTiming>> getSignals() async {
    final url = Uri.parse('$baseUrl/signals');
    print('Calling API: $url');
    try {
      final response = await http.get(url);
      print('Response (${response.statusCode}): ${response.body}');
      if (response.statusCode == 200) {
        Iterable l = json.decode(response.body);
        return List<SignalTiming>.from(
            l.map((model) => SignalTiming.fromJson(model)));
      } else {
        throw Exception('Failed to load signal data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling API: $e');
      rethrow;
    }
  }

  Future<List<TrafficAlert>> getAlerts() async {
    final url = Uri.parse('$baseUrl/alerts');
    print('Calling API: $url');
    try {
      final response = await http.get(url);
      print('Response (${response.statusCode}): ${response.body}');
      if (response.statusCode == 200) {
        Iterable l = json.decode(response.body);
        return List<TrafficAlert>.from(
            l.map((model) => TrafficAlert.fromJson(model)));
      } else {
        throw Exception('Failed to load alerts: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling API: $e');
      rethrow;
    }
  }

  Future<PredictionResponse> predict(
    int vehicles,
    int hour,
    int day,
    int dayOfWeek,
    int month,
    bool emergency,
  ) async {
    final url = Uri.parse('$baseUrl/predict');
    print('Calling API: $url with vehicles=$vehicles, emergency=$emergency');
    try {
      final response = await http
          .post(
            url,
            headers: <String, String>{
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonEncode(<String, dynamic>{
              'Vehicles': vehicles,
              'Hour': hour,
              'Day': day,
              'DayOfWeek': dayOfWeek,
              'Month': month,
              'emergency_vehicle': emergency,
            }),
          )
          .timeout(Duration(seconds: 5));
      print('Response (${response.statusCode}): ${response.body}');

      if (response.statusCode == 200) {
        return PredictionResponse.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to get prediction: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling API: $e');
      rethrow;
    }
  }

  Future<List<dynamic>> getLogs() async {
    final url = Uri.parse('$baseUrl/logs');
    print('Calling API: $url');
    try {
      final response = await http.get(url).timeout(Duration(seconds: 20));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load logs: ${response.statusCode}');
      }
    } catch (e) {
      print('Error: $e');
      throw Exception('Connection Failed: $e');
    }
  }

  Future<void> overrideSignal(String direction, int duration) async {
    final url = Uri.parse('$baseUrl/signals/override');
    print('Calling API: $url');
    try {
      final response = await http
          .post(
            url,
            headers: <String, String>{
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonEncode(<String, dynamic>{
              'direction': direction,
              'duration': duration,
            }),
          )
          .timeout(Duration(seconds: 10));

      print('Response (${response.statusCode}): ${response.body}');
      if (response.statusCode != 200) {
        throw Exception('Failed to override signal: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling API: $e');
      rethrow;
    }
  }

  Future<void> addAlert(String direction, String type, String message,
      String severity, int durationMinutes) async {
    final url = Uri.parse('$baseUrl/alerts');
    print('Calling API: $url');
    try {
      final response = await http
          .post(
            url,
            headers: <String, String>{
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonEncode(<String, dynamic>{
              'direction': direction,
              'type': type,
              'message': message,
              'severity': severity,
              'duration_minutes': durationMinutes,
            }),
          )
          .timeout(Duration(seconds: 10));

      print('Response (${response.statusCode}): ${response.body}');
      if (response.statusCode != 200) {
        throw Exception('Failed to add alert: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling API: $e');
      rethrow;
    }
  }
}
