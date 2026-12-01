import 'package:flutter/material.dart';
import '../models/vehicle_document.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = ApiService();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.getDashboard();
  }

  void _reload() => setState(() => _future = _api.getDashboard());

  Widget _stat(String label, Object value, IconData icon, Color color) {
    return SizedBox(
      width: 190,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            CircleAvatar(backgroundColor: color.withOpacity(0.15), child: Icon(icon, color: color)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$value', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text(label, style: const TextStyle(fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return errorView(snap.error, _reload);

          final d = snap.data!;
          final v = d['vehicles'] as Map<String, dynamic>;
          final docs = d['documents'] as Map<String, dynamic>;
          final m = d['maintenance'] as Map<String, dynamic>;
          final attention = (docs['attention'] as List)
              .map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>))
              .toList();
          final byType = (m['byType'] as List).cast<Map<String, dynamic>>();
          final recent = (m['recent'] as List).cast<Map<String, dynamic>>();

          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('Fleet', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _stat('Total vehicles', v['total'], Icons.directions_car, Colors.indigo),
              _stat('Active', v['active'], Icons.check_circle, Colors.green),
              _stat('Under maintenance', v['maintenance'], Icons.build, Colors.orange),
              _stat('Inactive', v['inactive'], Icons.pause_circle, Colors.grey),
              _stat('Drivers', (d['drivers'] as Map)['total'], Icons.badge, Colors.teal),
              _stat('Without driver', v['withoutDriver'], Icons.person_off, Colors.blueGrey),
            ]),
            _section('Document expiry'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _stat('Total documents', docs['total'], Icons.description, Colors.indigo),
              _stat('Expired', docs['expired'], Icons.error, Colors.red),
              _stat('Expiring in 30 days', docs['expiringSoon'], Icons.warning, Colors.orange),
              _stat('Valid', docs['valid'], Icons.verified, Colors.green),
            ]),
            const SizedBox(height: 8),
            if (attention.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('No documents need attention.'),
              )
            else
              Card(
                child: Column(
                  children: attention
                      .map((a) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.description),
                            title: Text('${a.vehicleNumber} - ${documentTypeLabels[a.documentType] ?? a.documentType}'),
                            subtitle: Text('Expiry: ${a.expiryDate}'),
                            trailing: statusChip(
                              a.expiryStatus == 'EXPIRED'
                                  ? 'Expired'
                                  : 'In ${a.daysToExpiry} days',
                              statusColor(a.expiryStatus),
                            ),
                          ))
                      .toList(),
                ),
              ),
            _section('Maintenance'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _stat('Total records', m['totalRecords'], Icons.build_circle, Colors.indigo),
              _stat('Total cost', money(m['totalCost'] as num), Icons.payments, Colors.deepPurple),
              _stat('Records this month', m['thisMonthRecords'], Icons.event, Colors.teal),
              _stat('Cost this month', money(m['thisMonthCost'] as num), Icons.paid, Colors.brown),
            ]),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Card(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text('Cost by type', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    if (byType.isEmpty)
                      const Padding(padding: EdgeInsets.all(16), child: Text('No records yet.')),
                    ...byType.map((t) => ListTile(
                          dense: true,
                          title: Text('${t['type']}'),
                          subtitle: Text('${t['count']} record(s)'),
                          trailing: Text(money(t['cost'] as num)),
                        )),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text('Recent maintenance', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    if (recent.isEmpty)
                      const Padding(padding: EdgeInsets.all(16), child: Text('No records yet.')),
                    ...recent.map((r) => ListTile(
                          dense: true,
                          title: Text('${r['vehicleNumber']} - ${r['maintenanceType']}'),
                          subtitle: Text('${r['serviceDate']} • ${r['vendor']}'),
                          trailing: Text(money(r['cost'] as num)),
                        )),
                  ]),
                ),
              ),
            ]),
          ]);
        },
      ),
    );
  }
}
