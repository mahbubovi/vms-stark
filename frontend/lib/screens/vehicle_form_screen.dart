import 'package:flutter/material.dart';
import '../models/vehicle.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';

class VehicleFormScreen extends StatefulWidget {
  final Vehicle? vehicle; // null = add, non-null = edit
  const VehicleFormScreen({super.key, this.vehicle});

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();
  late final TextEditingController _number;
  late final TextEditingController _make;
  late final TextEditingController _model;
  late final TextEditingController _owner;
  late String _type;
  late String _status;
  bool _saving = false;
  String? _serverError;

  bool get _isEdit => widget.vehicle != null;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    _number = TextEditingController(text: v?.vehicleNumber ?? '');
    _make = TextEditingController(text: v?.make ?? '');
    _model = TextEditingController(text: v?.model ?? '');
    _owner = TextEditingController(text: v?.ownerName ?? '');
    _type = (v != null && vehicleTypes.contains(v.vehicleType)) ? v.vehicleType : vehicleTypes.first;
    _status = v?.status ?? 'ACTIVE';
  }

  @override
  void dispose() {
    _number.dispose();
    _make.dispose();
    _model.dispose();
    _owner.dispose();
    super.dispose();
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _serverError = null;
    });
    final vehicle = Vehicle(
      vehicleNumber: _number.text.trim(),
      vehicleType: _type,
      make: _make.text.trim(),
      model: _model.text.trim(),
      ownerName: _owner.text.trim(),
      status: _status,
    );
    try {
      if (_isEdit) {
        await _api.updateVehicle(widget.vehicle!.id!, vehicle);
      } else {
        await _api.addVehicle(vehicle);
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _serverError = e.message); // e.g. duplicate vehicle number
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Vehicle' : 'Register Vehicle')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(children: [
                TextFormField(
                  controller: _number,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                      labelText: 'Vehicle Number', border: OutlineInputBorder()),
                  validator: (v) => _required(v, 'Vehicle number'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _type,
                  decoration: const InputDecoration(
                      labelText: 'Vehicle Type', border: OutlineInputBorder()),
                  items: vehicleTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setState(() => _type = v!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                  items: vehicleStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _status = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _make,
                  decoration: const InputDecoration(labelText: 'Make', border: OutlineInputBorder()),
                  validator: (v) => _required(v, 'Make'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _model,
                  decoration: const InputDecoration(labelText: 'Model', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _owner,
                  decoration:
                      const InputDecoration(labelText: 'Owner Name', border: OutlineInputBorder()),
                  validator: (v) => _required(v, 'Owner name'),
                ),
                if (_serverError != null) ...[
                  const SizedBox(height: 16),
                  Text(_serverError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_isEdit ? 'Update' : 'Register'),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
