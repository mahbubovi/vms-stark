import 'dart:async';
import 'package:flutter/material.dart';
import '../models/page_result.dart';
import '../models/vehicle.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';
import 'vehicle_detail_screen.dart';
import 'vehicle_form_screen.dart';

class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  static const _pageSize = 8;
  static const _sortOptions = {
    'id': 'Date added',
    'vehicleNumber': 'Vehicle number',
    'make': 'Make',
    'ownerName': 'Owner',
    'status': 'Status',
  };

  final _api = ApiService();
  final _searchCtl = TextEditingController();
  Timer? _debounce;
  late Future<PageResult<Vehicle>> _future;

  String? _status;
  String? _type;
  String _sortBy = 'id';
  String _direction = 'desc';
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtl.dispose();
    super.dispose();
  }

  Future<PageResult<Vehicle>> _fetch() => _api.getVehicles(
        search: _searchCtl.text,
        status: _status,
        type: _type,
        sortBy: _sortBy,
        direction: _direction,
        page: _page,
        size: _pageSize,
      );

  void _load() => setState(() => _future = _fetch());

  void _resetAndLoad(VoidCallback change) {
    change();
    _page = 0;
    _load();
  }

  Future<void> _openForm([Vehicle? vehicle]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VehicleFormScreen(vehicle: vehicle)),
    );
    if (saved == true) _load();
  }

  Future<void> _openDetail(Vehicle v) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => VehicleDetailScreen(vehicleId: v.id!, title: v.vehicleNumber)),
    );
    if (mounted) _load();
  }

  Future<void> _delete(Vehicle v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete vehicle'),
        content: Text('Delete ${v.vehicleNumber} together with its documents and maintenance records?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.deleteVehicle(v.id!);
      _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 280,
          child: TextField(
            controller: _searchCtl,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search number, make, model, owner, driver',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 400), () => _resetAndLoad(() {}));
            },
          ),
        ),
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String?>(
            value: _status,
            isDense: true,
            decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('All')),
              ...vehicleStatuses.map((s) => DropdownMenuItem<String?>(value: s, child: Text(s))),
            ],
            onChanged: (v) => _resetAndLoad(() => _status = v),
          ),
        ),
        SizedBox(
          width: 150,
          child: DropdownButtonFormField<String?>(
            value: _type,
            isDense: true,
            decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('All')),
              ...vehicleTypes.map((t) => DropdownMenuItem<String?>(value: t, child: Text(t))),
            ],
            onChanged: (v) => _resetAndLoad(() => _type = v),
          ),
        ),
        SizedBox(
          width: 170,
          child: DropdownButtonFormField<String>(
            value: _sortBy,
            isDense: true,
            decoration: const InputDecoration(labelText: 'Sort by', border: OutlineInputBorder()),
            items: _sortOptions.entries
                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                .toList(),
            onChanged: (v) => _resetAndLoad(() => _sortBy = v!),
          ),
        ),
        IconButton.outlined(
          tooltip: _direction == 'asc' ? 'Ascending' : 'Descending',
          icon: Icon(_direction == 'asc' ? Icons.arrow_upward : Icons.arrow_downward),
          onPressed: () => _resetAndLoad(() => _direction = _direction == 'asc' ? 'desc' : 'asc'),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vehicles'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Register Vehicle'),
      ),
      body: Column(children: [
        _filters(),
        Expanded(
          child: FutureBuilder<PageResult<Vehicle>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) return errorView(snap.error, _load);
              final result = snap.data!;
              if (result.items.isEmpty) {
                return const Center(child: Text('No vehicles found.'));
              }
              return Column(children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: result.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final v = result.items[i];
                      return Card(
                        child: ListTile(
                          onTap: () => _openDetail(v),
                          leading: const CircleAvatar(child: Icon(Icons.directions_car)),
                          title: Row(children: [
                            Text(v.vehicleNumber, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 8),
                            statusChip(v.status, statusColor(v.status)),
                          ]),
                          subtitle: Text(
                              '${v.vehicleType} • ${v.make} ${v.model}\nOwner: ${v.ownerName} • Driver: ${v.driver?.name ?? 'Unassigned'}'),
                          isThreeLine: true,
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit),
                                onPressed: () => _openForm(v)),
                            IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _delete(v)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconButton(
                      onPressed: result.page > 0
                          ? () {
                              _page = result.page - 1;
                              _load();
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('Page ${result.page + 1} of ${result.totalPages} • ${result.totalElements} vehicles'),
                    IconButton(
                      onPressed: result.page + 1 < result.totalPages
                          ? () {
                              _page = result.page + 1;
                              _load();
                            }
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ]),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}
