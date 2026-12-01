import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/vehicle_document.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';

class DocumentsTab extends StatefulWidget {
  final int vehicleId;
  const DocumentsTab({super.key, required this.vehicleId});

  @override
  State<DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<DocumentsTab> with AutomaticKeepAliveClientMixin {
  final _api = ApiService();
  late Future<List<VehicleDocument>> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = _api.getDocuments(widget.vehicleId);
  }

  void _reload() => setState(() => _future = _api.getDocuments(widget.vehicleId));

  Future<void> _upload() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _UploadDialog(vehicleId: widget.vehicleId),
    );
    if (ok == true) _reload();
  }

  Future<void> _delete(VehicleDocument d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete document'),
        content: Text('Delete ${d.originalFileName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.deleteDocument(d.id);
      _reload();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  String _expiryLabel(VehicleDocument d) {
    switch (d.expiryStatus) {
      case 'EXPIRED':
        return 'Expired';
      case 'EXPIRING_SOON':
        return 'Expires in ${d.daysToExpiry} days';
      case 'VALID':
        return 'Valid';
      default:
        return 'No expiry';
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _upload,
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload document'),
          ),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<VehicleDocument>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) return errorView(snap.error, _reload);
            final docs = snap.data!;
            if (docs.isEmpty) return const Center(child: Text('No documents uploaded yet.'));
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final d = docs[i];
                final number = d.documentNumber.isEmpty ? '' : ' • ${d.documentNumber}';
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.description),
                    title: Text('${documentTypeLabels[d.documentType] ?? d.documentType}$number'),
                    subtitle: Text('${d.originalFileName}\nExpiry: ${d.expiryDate ?? 'N/A'}'),
                    isThreeLine: true,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      statusChip(_expiryLabel(d), statusColor(d.expiryStatus)),
                      IconButton(
                        tooltip: 'Open file',
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => launchUrl(Uri.parse(_api.documentFileUrl(d.id)),
                            webOnlyWindowName: '_blank'),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _delete(d),
                      ),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

class _UploadDialog extends StatefulWidget {
  final int vehicleId;
  const _UploadDialog({required this.vehicleId});

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  // types that must have an expiry date (same rule as the backend)
  static const _expiryRequired = {'TAX_TOKEN', 'INSURANCE', 'FITNESS_CERTIFICATE'};

  final _api = ApiService();
  final _number = TextEditingController();
  String _type = 'REGISTRATION';
  DateTime? _expiry;
  PlatformFile? _file;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _file = result.files.first);
    }
  }

  Future<void> _save() async {
    if (_file == null || _file!.bytes == null) {
      setState(() => _error = 'Please choose a file');
      return;
    }
    if (_expiryRequired.contains(_type) && _expiry == null) {
      setState(() => _error = 'Expiry date is required for this document type');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.uploadDocument(
        vehicleId: widget.vehicleId,
        documentType: _type,
        documentNumber: _number.text,
        expiryDate: _expiry == null ? null : fmtDate(_expiry!),
        bytes: _file!.bytes!,
        fileName: _file!.name,
      );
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
      title: const Text('Upload document'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Document type', border: OutlineInputBorder()),
              items: documentTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(documentTypeLabels[t]!)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _number,
              decoration: const InputDecoration(
                  labelText: 'Document number (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await pickDate(context);
                if (d != null) setState(() => _expiry = d);
              },
              icon: const Icon(Icons.event),
              label: Text(_expiry == null
                  ? 'Pick expiry date${_expiryRequired.contains(_type) ? ' *' : ''}'
                  : 'Expiry: ${fmtDate(_expiry!)}'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(_file == null ? 'Choose file (PDF/JPG/PNG)' : _file!.name),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Upload'),
        ),
      ],
    );
  }
}
