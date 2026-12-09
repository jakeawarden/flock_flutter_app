import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/checklist_widgets.dart';
import '../widgets/common.dart';

class ChecklistsScreen extends StatefulWidget {
  final VoidCallback onAdd;
  const ChecklistsScreen({super.key, required this.onAdd});

  @override
  State<ChecklistsScreen> createState() => _ChecklistsScreenState();
}

class _ChecklistsScreenState extends State<ChecklistsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.search(_query);

    return PageBody(
      children: [
        PageHeader(
          eyebrow: 'Observation archive',
          title: 'Your checklists',
          subtitle: s.isSample
              ? 'This sample data shows what your personal dashboard can become.'
              : 'Every checklist and every bird.',
          onAdd: widget.onAdd,
        ),
        const SizedBox(height: 24),
        StatGrid(state: s),
        const SizedBox(height: 20),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('All checklists', style: serif(20)),
                    const SizedBox(height: 4),
                    Text(
                      _query.isEmpty
                          ? '${s.checklists.length} field records'
                          : '${list.length} of ${s.checklists.length} field records',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search species or locations',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Text(
                      s.checklists.isEmpty
                          ? 'No checklists yet. Tap "Add checklist" to start.'
                          : 'No checklists match "$_query".',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                )
              else
                for (final c in list) ...[
                  const Divider(height: 1, color: AppColors.border),
                  ChecklistTile(
                    checklist: c,
                    onTap: () => showChecklistSheet(context, c),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}
