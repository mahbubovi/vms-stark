class VehicleDocument {
  final int id;
  final int? vehicleId;
  final String vehicleNumber;
  final String documentType;
  final String documentNumber;
  final String? expiryDate;
  final String originalFileName;
  final String expiryStatus; // VALID, EXPIRING_SOON, EXPIRED, NO_EXPIRY
  final int? daysToExpiry;

  VehicleDocument({
    required this.id,
    this.vehicleId,
    required this.vehicleNumber,
    required this.documentType,
    required this.documentNumber,
    this.expiryDate,
    required this.originalFileName,
    required this.expiryStatus,
    this.daysToExpiry,
  });

  factory VehicleDocument.fromJson(Map<String, dynamic> j) => VehicleDocument(
        id: j['id'],
        vehicleId: j['vehicleId'],
        vehicleNumber: j['vehicleNumber'] ?? '',
        documentType: j['documentType'] ?? 'OTHER',
        documentNumber: j['documentNumber'] ?? '',
        expiryDate: j['expiryDate'],
        originalFileName: j['originalFileName'] ?? '',
        expiryStatus: j['expiryStatus'] ?? 'NO_EXPIRY',
        daysToExpiry: j['daysToExpiry'],
      );
}
