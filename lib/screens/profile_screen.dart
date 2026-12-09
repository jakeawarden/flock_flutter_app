import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  final User user;
  final VoidCallback onAdd;
  const ProfileScreen({super.key, required this.user, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = nameOf(user);

    return PageBody(
      children: [
        PageHeader(
          eyebrow: 'Your field story',
          title: "$name's profile",
          subtitle: s.isSample
              ? 'This sample data shows what your personal dashboard can become.'
              : 'Milestones and totals from your birding.',
          onAdd: onAdd,
        ),
        const SizedBox(height: 24),
        AppCard(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0E8DC),
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 38,
                    backgroundColor: AppColors.sand,
                    child: Text(initialsOf(name),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(name, style: serif(26)),
                const SizedBox(height: 2),
                Text(user.email ?? '',
                    style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 18),
                const Divider(color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      _ProfileStat(s.uniqueSpecies, 'Species'),
                      _ProfileStat(s.checklists.length, 'Lists'),
                      _ProfileStat(s.hotspotCount, 'Places'),
                    ],
                  ),
                ),
                const Divider(color: AppColors.border),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Field badges', style: serif(22)),
                        const SizedBox(height: 4),
                        const Text('Milestones from your birding journey',
                            style: TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  const Icon(Icons.workspace_premium_outlined,
                      color: AppColors.sand, size: 28),
                ],
              ),
              const SizedBox(height: 18),
              LayoutBuilder(builder: (context, c) {
                final w = (c.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final b in s.badges)
                      SizedBox(width: w, child: _BadgeTile(badge: b)),
                  ],
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Account & data', style: serif(22)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (s.checklists.isEmpty)
                    OutlinedButton.icon(
                      onPressed: () => s.loadSample(),
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Load sample data'),
                    ),
                  if (s.checklists.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => _confirmClear(context, s),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(s.isSample
                          ? 'Clear sample data'
                          : 'Delete all my checklists'),
                    ),
                  FilledButton.icon(
                    onPressed: AuthService.signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, AppState s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete everything?'),
        content: const Text(
            'All checklists stored for this account on this device will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await s.clearAll();
  }
}

class _ProfileStat extends StatelessWidget {
  final int value;
  final String label;
  const _ProfileStat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text('$value',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11, letterSpacing: 1.2, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final FieldBadge badge;
  const _BadgeTile({required this.badge});

  @override
  Widget build(BuildContext context) {
    final earned = badge.earned;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: earned ? const Color(0xFFEFF5EA) : const Color(0xFFFAFAF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: earned ? const Color(0xFFCFE0CB) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: earned ? AppColors.sage : const Color(0xFFEAEBE5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  badge.icon,
                  size: 20,
                  color: earned ? AppColors.sageDark : const Color(0xFF9AA39C),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(badge.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(badge.description,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: badge.progress,
              minHeight: 5,
              color: earned ? AppColors.sageDark : AppColors.sand,
              backgroundColor: const Color(0xFFE3E5DC),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(earned ? 'Earned' : '${badge.current} / ${badge.target}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted)),
              Text('${(badge.progress * 100).round()}%',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
