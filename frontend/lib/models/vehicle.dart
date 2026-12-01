import 'driver.dart';

class Vehicle {
  final int? id;
  final String vehicleNumber;
  final String vehicleType;
  final String make;
  final String model;
  final String ownerName;
  final String status;
  final Driver? driver;

  Vehicle({
    this.id,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.make,
    required this.model,
    required this.ownerName,
    this.status = 'ACTIVE',
    this.driver,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
        id: json['id'],
        vehicleNumber: json['vehicleNumber'] ?? '',
        vehicleType: json['vehicleType'] ?? '',
        make: json['make'] ?? '',
        model: json['model'] ?? '',
        ownerName: json['ownerName'] ?? '',
        status: json['status'] ?? 'ACTIVE',
        driver: json['driver'] != null ? Driver.fromJson(json['driver']) : null,
      );

  Map<String, dynamic> toJson() => {
        'vehicleNumber': vehicleNumber,
        'vehicleType': vehicleType,
        'make': make,
        'model': model,
        'ownerName': ownerName,
        'status': status,
      };
}
