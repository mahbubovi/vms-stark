import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';

class DriverFormScreen extends StatefulWidget {
  final Driver? driver; // null = add, non-null = edit
  const DriverFormScreen({super.key, this.driver});

  @override
  State<DriverFormScreen> createState() => _DriverFormScreenState();
}

class _DriverFormScreenState extends State<DriverFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();
  late final TextEditingController _name;
  late final TextEditingController _license;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  DateTime? _licenseExpiry;
  bool _saving = false;
  String? _serverError;

  bool get _isEdit => widget.driver != null;

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    _name = TextEditingController(text: d?.name ?? '');
    _license = TextEditingController(text: d?.licenseNumber ?? '');
    _phone = TextEditingController(text: d?.phone ?? '');
    _email = TextEditingController(text: d?.email ?? '');
    _licenseExpiry = d?.licenseExpiryDate == null ? null : DateTime.tryParse(d!.licenseExpiryDate!);
  }

  @override
  void dispose() {
    _name.dispose();
    _license.dispose();
    _phone.dispose();
    _email.dispose();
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
    final driver = Driver(
      name: _name.text.trim(),
      licenseNumber: _license.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      licenseExpiryDate: _licenseExpiry == null ? null : fmtDate(_licenseExpiry!),
    );
    try {
      if (_isEdit) {
        await _api.updateDriver(widget.driver!.id!, driver);
      } else {
        await _api.addDriver(driver);
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _serverError = e.message); // e.g. duplicate license number
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Driver' : 'Add Driver')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder()),
                  validator: (v) => _required(v, 'Name'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _license,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'License number', border: OutlineInputBorder()),
                  validator: (v) => _required(v, 'License number'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder()),
                  validator: (v) => _required(v, 'Phone'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email (optional)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final d = await pickDate(context,
                          initial: _licenseExpiry == null ? null : fmtDate(_licenseExpiry!));
                      if (d != null) setState(() => _licenseExpiry = d);
                    },
                    icon: const Icon(Icons.event),
                    label: Text(_licenseExpiry == null
                        ? 'License expiry date (optional)'
                        : 'License expiry: ${fmtDate(_licenseExpiry!)}'),
                  ),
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
                        : Text(_isEdit ? 'Update' : 'Save'),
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
