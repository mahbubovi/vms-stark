class MaintenanceRecord {
  final int? id;
  final String serviceDate; // yyyy-MM-dd
  final String maintenanceType;
  final double cost;
  final String vendor;
  final String notes;
  final String vehicleNumber;

  MaintenanceRecord({
    this.id,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.vendor,
    this.notes = '',
    this.vehicleNumber = '',
  });

  factory MaintenanceRecord.fromJson(Map<String, dynamic> j) => MaintenanceRecord(
        id: j['id'],
        serviceDate: j['serviceDate'] ?? '',
        maintenanceType: j['maintenanceType'] ?? '',
        cost: (j['cost'] as num?)?.toDouble() ?? 0,
        vendor: j['vendor'] ?? '',
        notes: j['notes'] ?? '',
        vehicleNumber: j['vehicleNumber'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'serviceDate': serviceDate,
        'maintenanceType': maintenanceType,
        'cost': cost,
        'vendor': vendor,
        'notes': notes,
      };
}
