class Driver {
  final int? id;
  final String name;
  final String licenseNumber;
  final String phone;
  final String email;
  final String? licenseExpiryDate; // yyyy-MM-dd

  Driver({
    this.id,
    required this.name,
    required this.licenseNumber,
    required this.phone,
    this.email = '',
    this.licenseExpiryDate,
  });

  factory Driver.fromJson(Map<String, dynamic> j) => Driver(
        id: j['id'],
        name: j['name'] ?? '',
        licenseNumber: j['licenseNumber'] ?? '',
        phone: j['phone'] ?? '',
        email: j['email'] ?? '',
        licenseExpiryDate: j['licenseExpiryDate'],
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'licenseNumber': licenseNumber,
        'phone': phone,
        'email': email.isEmpty ? null : email,
        'licenseExpiryDate': licenseExpiryDate,
      };
}
