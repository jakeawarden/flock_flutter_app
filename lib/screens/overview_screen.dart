import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/birding_map.dart';
import '../widgets/checklist_widgets.dart';
import '../widgets/common.dart';

class OverviewScreen extends StatelessWidget {
  final VoidCallback onAdd;
  final VoidCallback onViewAll;
  const OverviewScreen({super.key, required this.onAdd, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final first = nameOf(FirebaseAuth.instance.currentUser).split(' ').first;

    return PageBody(
      children: [
        PageHeader(
          eyebrow: '${greeting()}, $first',
          title: 'Where will you wander next?',
          subtitle: s.isSample
              ? 'This sample data shows what your personal dashboard can become.'
              : 'Your birding at a glance.',
          onAdd: onAdd,
        ),
        const SizedBox(height: 24),
        StatGrid(state: s),
        const SizedBox(height: 20),
        if (s.loading && s.checklists.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (s.checklists.isEmpty)
          _EmptyState(onAdd: onAdd)
        else ...[
          BirdingMapCard(hotspots: s.hotspots),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Recent checklists', style: serif(20)),
                      ),
                      TextButton(
                        onPressed: onViewAll,
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                ),
                for (final c in s.checklists.take(3)) ...[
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
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            const IconTile(
              icon: Icons.flutter_dash,
              tint: AppColors.sage,
              color: AppColors.sageDark,
              size: 56,
            ),
            const SizedBox(height: 16),
            Text('Your field journal is empty', style: serif(22)),
            const SizedBox(height: 8),
            const Text(
              'Import an eBird CSV or enter a checklist by hand to see your '
              'map and stats come to life.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                AddChecklistButton(onPressed: onAdd),
                OutlinedButton(
                  onPressed: () => context.read<AppState>().loadSample(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Load sample data'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
