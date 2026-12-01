import 'package:flutter/material.dart';

const vehicleStatuses = ['ACTIVE', 'INACTIVE', 'MAINTENANCE'];
const vehicleTypes = ['Car', 'Truck', 'Van', 'Bus', 'Motorcycle'];
const documentTypes = ['REGISTRATION', 'TAX_TOKEN', 'INSURANCE', 'FITNESS_CERTIFICATE', 'OTHER'];
const documentTypeLabels = {
  'REGISTRATION': 'Registration',
  'TAX_TOKEN': 'Tax Token',
  'INSURANCE': 'Insurance',
  'FITNESS_CERTIFICATE': 'Fitness Certificate',
  'OTHER': 'Other',
};
const maintenanceTypes = [
  'General Service', 'Oil Change', 'Tire Replacement', 'Brake Service',
  'Engine Repair', 'Battery', 'Other',
];

String fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String money(num v) => 'BDT ${v.toStringAsFixed(2)}';

Future<DateTime?> pickDate(BuildContext context, {String? initial}) {
  final init = (initial != null && initial.isNotEmpty) ? DateTime.tryParse(initial) : null;
  return showDatePicker(
    context: context,
    initialDate: init ?? DateTime.now(),
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Color statusColor(String s) {
  switch (s) {
    case 'ACTIVE':
    case 'VALID':
      return Colors.green;
    case 'MAINTENANCE':
    case 'EXPIRING_SOON':
      return Colors.orange;
    case 'EXPIRED':
      return Colors.red;
    case 'INACTIVE':
      return Colors.grey;
    default:
      return Colors.blueGrey;
  }
}

Widget statusChip(String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );

Widget errorView(Object? error, VoidCallback retry) => Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$error'),
        const SizedBox(height: 12),
        FilledButton(onPressed: retry, child: const Text('Retry')),
      ]),
    );
