// Models mirroring the Flask /api responses.

class DeviceStatus {
  final String deviceStatus; // "connected" / "disconnected"
  final String gpsStatus; // "active" / "searching"
  final double? latitude;
  final double? longitude;
  final int satellites;
  final int? distance;
  final bool tamper;

  DeviceStatus({
    required this.deviceStatus,
    required this.gpsStatus,
    required this.latitude,
    required this.longitude,
    required this.satellites,
    required this.distance,
    required this.tamper,
  });

  factory DeviceStatus.fromJson(Map<String, dynamic> j) => DeviceStatus(
        deviceStatus: j['device_status'] ?? 'disconnected',
        gpsStatus: j['gps_status'] ?? 'searching',
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        satellites: (j['satellites'] as num?)?.toInt() ?? 0,
        distance: (j['distance'] as num?)?.toInt(),
        tamper: j['tamper'] ?? false,
      );

  bool get isConnected => deviceStatus == 'connected';
  bool get hasFix => gpsStatus == 'active';
}

class LuggageNotification {
  final String type;
  final String message;
  final String time;

  LuggageNotification({
    required this.type,
    required this.message,
    required this.time,
  });

  factory LuggageNotification.fromJson(Map<String, dynamic> j) =>
      LuggageNotification(
        type: j['type'] ?? 'tamper',
        message: j['message'] ?? '',
        time: j['time'] ?? '',
      );
}
