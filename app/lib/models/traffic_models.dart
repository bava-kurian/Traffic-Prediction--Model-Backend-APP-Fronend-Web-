class TrafficData {
  final String timestamp;
  final String location;
  final int vehicleCount;
  final double avgSpeed;
  final String congestionLevel;

  TrafficData({
    required this.timestamp,
    required this.location,
    required this.vehicleCount,
    required this.avgSpeed,
    required this.congestionLevel,
  });

  factory TrafficData.fromJson(Map<String, dynamic> json) {
    return TrafficData(
      timestamp: json['timestamp'],
      location: json['location'],
      vehicleCount: json['vehicle_count'],
      avgSpeed: json['avg_speed'].toDouble(),
      congestionLevel: json['congestion_level'],
    );
  }
}

class SignalTiming {
  final String intersectionId;
  final String currentState;
  final int durationRemaining;
  final String nextSwitch;

  SignalTiming({
    required this.intersectionId,
    required this.currentState,
    required this.durationRemaining,
    required this.nextSwitch,
  });

  factory SignalTiming.fromJson(Map<String, dynamic> json) {
    return SignalTiming(
      intersectionId: json['intersection_id'],
      currentState: json['current_state'],
      durationRemaining: json['duration_remaining'],
      nextSwitch: json['next_switch'],
    );
  }
}

class TrafficAlert {
  final String id;
  final String type;
  final String message;
  final String severity;
  final String timestamp;

  TrafficAlert({
    required this.id,
    required this.type,
    required this.message,
    required this.severity,
    required this.timestamp,
  });

  factory TrafficAlert.fromJson(Map<String, dynamic> json) {
    return TrafficAlert(
      id: json['id'],
      type: json['type'],
      message: json['message'],
      severity: json['severity'],
      timestamp: json['timestamp'],
    );
  }
}

class PredictionResponse {
  final int predictedVehicleCount;
  final int signalDuration;
  final bool emergencyOverride;

  PredictionResponse({
    required this.predictedVehicleCount,
    required this.signalDuration,
    required this.emergencyOverride,
  });

  factory PredictionResponse.fromJson(Map<String, dynamic> json) {
    return PredictionResponse(
      predictedVehicleCount: json['predicted_vehicle_count'],
      signalDuration: json['signal_duration'],
      emergencyOverride: json['emergency_override'],
    );
  }
}
