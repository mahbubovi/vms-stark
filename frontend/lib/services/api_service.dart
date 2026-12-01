import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/driver.dart';
import '../models/maintenance_record.dart';
import '../models/page_result.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  static const String root =
      String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8080/api');
  static const _json = {'Content-Type': 'application/json'};

  Uri _u(String path, [Map<String, String>? query]) =>
      Uri.parse('$root$path').replace(queryParameters: query);

  // ---------------- vehicles ----------------
  Future<PageResult<Vehicle>> getVehicles({
    String search = '',
    String? status,
    String? type,
    String sortBy = 'id',
    String direction = 'desc',
    int page = 0,
    int size = 8,
  }) async {
    final q = <String, String>{
      'sortBy': sortBy,
      'direction': direction,
      'page': '$page',
      'size': '$size',
    };
    if (search.trim().isNotEmpty) q['search'] = search.trim();
    if (status != null) q['status'] = status;
    if (type != null) q['type'] = type;
    final res = await _send(() => http.get(_u('/vehicles', q)));
    final data = jsonDecode(res.body);
    return PageResult<Vehicle>(
      items: (data['content'] as List).map((e) => Vehicle.fromJson(e)).toList(),
      page: data['page'],
      totalPages: data['totalPages'],
      totalElements: data['totalElements'],
    );
  }

  Future<Vehicle> getVehicle(int id) async {
    final res = await _send(() => http.get(_u('/vehicles/$id')));
    return Vehicle.fromJson(jsonDecode(res.body));
  }

  Future<Vehicle> addVehicle(Vehicle v) async {
    final res = await _send(
        () => http.post(_u('/vehicles'), headers: _json, body: jsonEncode(v.toJson())));
    return Vehicle.fromJson(jsonDecode(res.body));
  }

  Future<Vehicle> updateVehicle(int id, Vehicle v) async {
    final res = await _send(
        () => http.put(_u('/vehicles/$id'), headers: _json, body: jsonEncode(v.toJson())));
    return Vehicle.fromJson(jsonDecode(res.body));
  }

  Future<Vehicle> updateStatus(int id, String status) async {
    final res = await _send(() => http.patch(_u('/vehicles/$id/status'),
        headers: _json, body: jsonEncode({'status': status})));
    return Vehicle.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteVehicle(int id) async {
    await _send(() => http.delete(_u('/vehicles/$id')));
  }

  // ---------------- drivers ----------------
  Future<List<Driver>> getDrivers({String search = ''}) async {
    final q = search.trim().isEmpty ? null : {'search': search.trim()};
    final res = await _send(() => http.get(_u('/drivers', q)));
    return (jsonDecode(res.body) as List).map((e) => Driver.fromJson(e)).toList();
  }

  Future<List<Driver>> getAvailableDrivers() async {
    final res = await _send(() => http.get(_u('/drivers/available')));
    return (jsonDecode(res.body) as List).map((e) => Driver.fromJson(e)).toList();
  }

  Future<void> addDriver(Driver d) async {
    await _send(() => http.post(_u('/drivers'), headers: _json, body: jsonEncode(d.toJson())));
  }

  Future<void> updateDriver(int id, Driver d) async {
    await _send(
        () => http.put(_u('/drivers/$id'), headers: _json, body: jsonEncode(d.toJson())));
  }

  Future<void> deleteDriver(int id) async {
    await _send(() => http.delete(_u('/drivers/$id')));
  }

  // ---------------- driver assignment ----------------
  Future<Vehicle> assignDriver(int vehicleId, int driverId) async {
    final res = await _send(() => http.put(_u('/vehicles/$vehicleId/driver/$driverId')));
    return Vehicle.fromJson(jsonDecode(res.body));
  }

  Future<Vehicle> unassignDriver(int vehicleId) async {
    final res = await _send(() => http.delete(_u('/vehicles/$vehicleId/driver')));
    return Vehicle.fromJson(jsonDecode(res.body));
  }

  // ---------------- documents ----------------
  Future<List<VehicleDocument>> getDocuments(int vehicleId) async {
    final res = await _send(() => http.get(_u('/vehicles/$vehicleId/documents')));
    return (jsonDecode(res.body) as List).map((e) => VehicleDocument.fromJson(e)).toList();
  }

  Future<void> uploadDocument({
    required int vehicleId,
    required String documentType,
    String documentNumber = '',
    String? expiryDate,
    required Uint8List bytes,
    required String fileName,
  }) async {
    await _send(() async {
      final req = http.MultipartRequest('POST', _u('/vehicles/$vehicleId/documents'))
        ..fields['documentType'] = documentType
        ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
      if (documentNumber.trim().isNotEmpty) req.fields['documentNumber'] = documentNumber.trim();
      if (expiryDate != null) req.fields['expiryDate'] = expiryDate;
      final streamed = await req.send();
      return http.Response.fromStream(streamed);
    });
  }

  Future<void> deleteDocument(int id) async {
    await _send(() => http.delete(_u('/documents/$id')));
  }

  String documentFileUrl(int id) => '$root/documents/$id/file';

  // ---------------- maintenance ----------------
  Future<List<MaintenanceRecord>> getMaintenance(int vehicleId) async {
    final res = await _send(() => http.get(_u('/vehicles/$vehicleId/maintenance')));
    return (jsonDecode(res.body) as List).map((e) => MaintenanceRecord.fromJson(e)).toList();
  }

  Future<void> addMaintenance(int vehicleId, MaintenanceRecord r) async {
    await _send(() => http.post(_u('/vehicles/$vehicleId/maintenance'),
        headers: _json, body: jsonEncode(r.toJson())));
  }

  Future<void> updateMaintenance(int id, MaintenanceRecord r) async {
    await _send(() =>
        http.put(_u('/maintenance/$id'), headers: _json, body: jsonEncode(r.toJson())));
  }

  Future<void> deleteMaintenance(int id) async {
    await _send(() => http.delete(_u('/maintenance/$id')));
  }

  // ---------------- dashboard ----------------
  Future<Map<String, dynamic>> getDashboard() async {
    final res = await _send(() => http.get(_u('/dashboard')));
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ---------------- shared request wrapper ----------------
  Future<http.Response> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call();
    } catch (_) {
      throw ApiException('Cannot reach server. Is the Spring Boot backend running?');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return res;
    String msg;
    try {
      msg = jsonDecode(res.body)['message'] ?? 'Error ${res.statusCode}';
    } catch (_) {
      msg = 'Error ${res.statusCode}';
    }
    throw ApiException(msg);
  }
}
