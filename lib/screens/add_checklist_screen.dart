import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class _SpeciesRow {
  final name = TextEditingController();
  final count = TextEditingController(text: '1');
  void dispose() {
    name.dispose();
    count.dispose();
  }
}

/// Add data: import an eBird CSV, or enter a checklist manually.
class AddChecklistScreen extends StatefulWidget {
  const AddChecklistScreen({super.key});

  @override
  State<AddChecklistScreen> createState() => _AddChecklistScreenState();
}

class _AddChecklistScreenState extends State<AddChecklistScreen> {
  final _location = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _comments = TextEditingController();
  final List<_SpeciesRow> _rows = [_SpeciesRow()];
  DateTime _date = DateTime.now();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _location.dispose();
    _lat.dispose();
    _lng.dispose();
    _comments.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _importCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
    if (file == null) return;

    List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      setState(() => _error = 'Could not read that file.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final summary =
          await state.importCsv(utf8.decode(bytes, allowMalformed: true));
      if (!mounted) return;
      if (summary.added == 0) {
        setState(() => _error = summary.duplicates > 0
            ? 'Those checklists are already in your log.'
            : 'No checklists were found in that file.');
        return;
      }
      navigator.pop();
      messenger.showSnackBar(SnackBar(
        content: Text(
          'Imported ${summary.added} checklist${summary.added == 1 ? '' : 's'}'
          '${summary.duplicates > 0 ? ' (${summary.duplicates} already in your log)' : ''}.',
        ),
      ));
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _saveManual() async {
    final location = _location.text.trim();
    if (location.isEmpty) {
      setState(() => _error = 'Enter a location name.');
      return;
    }

    double? lat;
    double? lng;
    if (_lat.text.trim().isNotEmpty || _lng.text.trim().isNotEmpty) {
      lat = double.tryParse(_lat.text.trim());
      lng = double.tryParse(_lng.text.trim());
      if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
        setState(() => _error =
            'Latitude must be -90 to 90 and longitude -180 to 180 (or leave both blank).');
        return;
      }
    }

    final obs = <Observation>[];
    for (final r in _rows) {
      final n = r.name.text.trim();
      if (n.isEmpty) continue;
      final c = int.tryParse(r.count.text.trim()) ?? 1;
      obs.add(Observation(commonName: n, count: c < 1 ? 1 : c));
    }
    if (obs.isEmpty) {
      setState(() => _error = 'Add at least one species.');
      return;
    }

    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    await context.read<AppState>().addManual(
          location: location,
          date: _date,
          lat: lat,
          lng: lng,
          comments: _comments.text.trim(),
          observations: obs,
        );
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add checklist', style: serif(20)),
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: PageBody(
        children: [
          AppCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Import from eBird', style: serif(20)),
                const SizedBox(height: 6),
                const Text(
                  'On ebird.org go to My eBird > Download My Data, then pick the '
                  'MyEBirdData.csv file here. Checklists you have already '
                  'imported are skipped.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _importCsv,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Choose CSV file'),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Manual entry', style: serif(20)),
                const SizedBox(height: 16),
                TextField(
                  controller: _location,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(fmtDate(_date)),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _lat,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        decoration: const InputDecoration(
                            labelText: 'Latitude (optional)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _lng,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        decoration: const InputDecoration(
                            labelText: 'Longitude (optional)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add coordinates to show this location on your map.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 18),
                const Text('Species',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (var i = 0; i < _rows.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _rows[i].name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                                labelText: 'Common name'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _rows[i].count,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Count'),
                          ),
                        ),
                        IconButton(
                          onPressed: _rows.length == 1
                              ? null
                              : () => setState(() {
                                    _rows.removeAt(i).dispose();
                                  }),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  onPressed: () => setState(() => _rows.add(_SpeciesRow())),
                  icon: const Icon(Icons.add),
                  label: const Text('Add species'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _comments,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: TextStyle(color: Colors.red.shade700)),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _saveManual,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Save checklist',
                    style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
