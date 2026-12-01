import 'package:flutter/material.dart';
import '../models/driver.dart';
import '../models/vehicle.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';
import 'documents_tab.dart';
import 'maintenance_tab.dart';

class VehicleDetailScreen extends StatelessWidget {
  final int vehicleId;
  final String title;
  const VehicleDetailScreen({super.key, required this.vehicleId, required this.title});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.info), text: 'Overview'),
            Tab(icon: Icon(Icons.description), text: 'Documents'),
            Tab(icon: Icon(Icons.build), text: 'Maintenance'),
          ]),
        ),
        body: TabBarView(children: [
          _OverviewTab(vehicleId: vehicleId),
          DocumentsTab(vehicleId: vehicleId),
          MaintenanceTab(vehicleId: vehicleId),
        ]),
      ),
    );
  }
}

class _OverviewTab extends StatefulWidget {
  final int vehicleId;
  const _OverviewTab({required this.vehicleId});

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> with AutomaticKeepAliveClientMixin {
  final _api = ApiService();
  Vehicle? _vehicle;
  List<Driver> _available = [];
  int? _selectedDriverId;
  Object? _error;
  bool _loading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final v = await _api.getVehicle(widget.vehicleId);
      final drivers = await _api.getAvailableDrivers();
      setState(() {
        _vehicle = v;
        _available = drivers;
        _selectedDriverId = null;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.grey))),
          Expanded(child: Text(value)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading && _vehicle == null) return const Center(child: CircularProgressIndicator());
    if (_error != null && _vehicle == null) return errorView(_error, _load);
    final v = _vehicle!;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Vehicle details', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _row('Number', v.vehicleNumber),
                _row('Type', v.vehicleType),
                _row('Make / Model', '${v.make} ${v.model}'),
                _row('Owner', v.ownerName),
              ]),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Status', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(children: [
                  statusChip(v.status, statusColor(v.status)),
                  const SizedBox(width: 16),
                  DropdownButton<String>(
                    value: v.status,
                    items: vehicleStatuses
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (s) {
                      if (s != null && s != v.status) {
                        _run(() => _api.updateStatus(v.id!, s));
                      }
                    },
                  ),
                ]),
              ]),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Assigned driver', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (v.driver == null)
                  const Text('No driver assigned')
                else ...[
                  _row('Name', v.driver!.name),
                  _row('License', v.driver!.licenseNumber),
                  _row('Phone', v.driver!.phone),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () => _run(() async {
                      await _api.unassignDriver(v.id!);
                    }),
                    icon: const Icon(Icons.person_remove),
                    label: const Text('Unassign driver'),
                  ),
                ],
                const Divider(height: 28),
                Text(v.driver == null ? 'Assign a driver' : 'Change driver',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (_available.isEmpty)
                  const Text('No unassigned drivers available. Add drivers in the Drivers tab.')
                else
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _selectedDriverId,
                        isDense: true,
                        decoration: const InputDecoration(
                            labelText: 'Available drivers', border: OutlineInputBorder()),
                        items: _available
                            .map((d) => DropdownMenuItem(
                                value: d.id, child: Text('${d.name} (${d.licenseNumber})')))
                            .toList(),
                        onChanged: (id) => setState(() => _selectedDriverId = id),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _selectedDriverId == null
                          ? null
                          : () => _run(() async {
                                await _api.assignDriver(v.id!, _selectedDriverId!);
                              }),
                      child: Text(v.driver == null ? 'Assign' : 'Change'),
                    ),
                  ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
