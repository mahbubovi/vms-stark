import 'package:flutter/material.dart';
import '../models/maintenance_record.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';

class MaintenanceTab extends StatefulWidget {
  final int vehicleId;
  const MaintenanceTab({super.key, required this.vehicleId});

  @override
  State<MaintenanceTab> createState() => _MaintenanceTabState();
}

class _MaintenanceTabState extends State<MaintenanceTab> with AutomaticKeepAliveClientMixin {
  final _api = ApiService();
  late Future<List<MaintenanceRecord>> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = _api.getMaintenance(widget.vehicleId);
  }

  void _reload() => setState(() => _future = _api.getMaintenance(widget.vehicleId));

  Future<void> _openForm([MaintenanceRecord? record]) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _MaintenanceDialog(vehicleId: widget.vehicleId, record: record),
    );
    if (ok == true) _reload();
  }

  Future<void> _delete(MaintenanceRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete record'),
        content: Text('Delete ${r.maintenanceType} on ${r.serviceDate}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.deleteMaintenance(r.id!);
      _reload();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<MaintenanceRecord>>(
      future: _future,
      builder: (context, snap) {
        final records = snap.data ?? [];
        final total = records.fold<double>(0, (sum, r) => sum + r.cost);
        return Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Text(
                  snap.hasData ? '${records.length} record(s) • Total cost: ${money(total)}' : '',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add record'),
              ),
            ]),
          ),
          Expanded(
            child: Builder(builder: (_) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) return errorView(snap.error, _reload);
              if (records.isEmpty) return const Center(child: Text('No maintenance history yet.'));
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: records.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final r = records[i];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.build)),
                      title: Text('${r.maintenanceType} • ${money(r.cost)}'),
                      subtitle: Text(
                          '${r.serviceDate} • ${r.vendor}${r.notes.isEmpty ? '' : '\n${r.notes}'}'),
                      isThreeLine: r.notes.isNotEmpty,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit),
                            onPressed: () => _openForm(r)),
                        IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _delete(r)),
                      ]),
                    ),
                  );
                },
              );
            }),
          ),
        ]);
      },
    );
  }
}

class _MaintenanceDialog extends StatefulWidget {
  final int vehicleId;
  final MaintenanceRecord? record;
  const _MaintenanceDialog({required this.vehicleId, this.record});

  @override
  State<_MaintenanceDialog> createState() => _MaintenanceDialogState();
}

class _MaintenanceDialogState extends State<_MaintenanceDialog> {
  final _api = ApiService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cost;
  late final TextEditingController _vendor;
  late final TextEditingController _notes;
  late String _type;
  late List<String> _types;
  DateTime? _date;
  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.record != null;

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    _cost = TextEditingController(text: r == null ? '' : r.cost.toStringAsFixed(2));
    _vendor = TextEditingController(text: r?.vendor ?? '');
    _notes = TextEditingController(text: r?.notes ?? '');
    _types = [...maintenanceTypes];
    if (r != null && !_types.contains(r.maintenanceType)) _types.add(r.maintenanceType);
    _type = r?.maintenanceType ?? _types.first;
    _date = r == null ? DateTime.now() : DateTime.tryParse(r.serviceDate);
  }

  @override
  void dispose() {
    _cost.dispose();
    _vendor.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_date == null) {
      setState(() => _error = 'Service date is required');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final record = MaintenanceRecord(
      serviceDate: fmtDate(_date!),
      maintenanceType: _type,
      cost: double.parse(_cost.text.trim()),
      vendor: _vendor.text.trim(),
      notes: _notes.text.trim(),
    );
    try {
      if (_isEdit) {
        await _api.updateMaintenance(widget.record!.id!, record);
      } else {
        await _api.addMaintenance(widget.vehicleId, record);
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit maintenance record' : 'Add maintenance record'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await pickDate(context, initial: _date == null ? null : fmtDate(_date!));
                  if (d != null) setState(() => _date = d);
                },
                icon: const Icon(Icons.event),
                label: Text(_date == null ? 'Pick service date' : 'Date: ${fmtDate(_date!)}'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Maintenance type', border: OutlineInputBorder()),
                items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cost,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Cost (BDT)', border: OutlineInputBorder()),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null) return 'Enter a valid cost';
                  if (n < 0) return 'Cost cannot be negative';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _vendor,
                decoration: const InputDecoration(labelText: 'Workshop / vendor', border: OutlineInputBorder()),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Workshop/vendor is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Notes (optional)', border: OutlineInputBorder()),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_isEdit ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}
