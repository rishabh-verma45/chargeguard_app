class TransactionModel {
  final String id;
  final String stationId;
  final double energyConsumed;
  final double amountDeducted;
  final int timestamp;
  final String type; // "DEBIT" for charging, "CREDIT" for wallet top-up

  TransactionModel({
    this.id = '',
    this.stationId = '',
    this.energyConsumed = 0.0,
    this.amountDeducted = 0.0,
    this.timestamp = 0,
    this.type = 'DEBIT',
  });

  factory TransactionModel.fromMap(String id, Map<String, dynamic> map) {
    return TransactionModel(
      id: id,
      stationId: map['stationId'] ?? '',
      energyConsumed: (map['energyConsumed'] ?? 0.0).toDouble(),
      amountDeducted: (map['amountDeducted'] ?? 0.0).toDouble(),
      timestamp: (map['timestamp'] ?? 0).toInt(),
      type: map['type'] ?? 'DEBIT',
    );
  }
}

class StationData {
  final String uid;
  final String batteryId;
  final double voltage;
  final double current;
  final int temperature;
  final int humidity;
  final double soc;
  final int healthPercent;
  final double energyConsumed;
  final double walletBalance;
  final int status;
  final int heartbeat;
  final int rssi;

  StationData({
    this.uid = '',
    this.batteryId = '',
    this.voltage = 0.0,
    this.current = 0.0,
    this.temperature = 0,
    this.humidity = 0,
    this.soc = 0.0,
    this.healthPercent = 0,
    this.energyConsumed = 0.0,
    this.walletBalance = 0.0,
    this.status = 0,
    this.heartbeat = 0,
    this.rssi = 0,
  });

  factory StationData.fromMap(Map<String, dynamic> map) {
    return StationData(
      uid: map['uid'] ?? '',
      batteryId: map['batteryId'] ?? '',
      voltage: (map['voltage'] ?? 0.0).toDouble(),
      current: (map['current'] ?? 0.0).toDouble(),
      temperature: (map['temperature'] ?? 0).toInt(),
      humidity: (map['humidity'] ?? 0).toInt(),
      soc: (map['soc'] ?? 0.0).toDouble(),
      healthPercent: (map['healthPercent'] ?? 0).toInt(),
      energyConsumed: (map['energyConsumed'] ?? 0.0).toDouble(),
      walletBalance: (map['walletBalance'] ?? 0.0).toDouble(),
      status: (map['status'] ?? 0).toInt(),
      heartbeat: (map['heartbeat'] ?? 0).toInt(),
      rssi: (map['rssi'] ?? 0).toInt(),
    );
  }
}

class UserProfile {
  final String name;
  final double wallet;
  final String batteryId;
  final int totalSessions;

  UserProfile({
    this.name = 'Unknown',
    this.wallet = 0.0,
    this.batteryId = 'N/A',
    this.totalSessions = 0,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'] ?? 'Unknown',
      wallet: (map['wallet'] ?? 0.0).toDouble(),
      batteryId: map['batteryId'] ?? 'N/A',
      totalSessions: (map['totalSessions'] ?? 0).toInt(),
    );
  }
}