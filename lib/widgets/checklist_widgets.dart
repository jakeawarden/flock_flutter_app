import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import 'common.dart';

class _Dot extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Dot(this.label, this.bg, this.fg);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.card, width: 2),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// Overlapping species initials ("BC", "RB", "+1") shown on each row.
class AvatarStack extends StatelessWidget {
  final List<Observation> observations;
  const AvatarStack({super.key, required this.observations});

  static const _colors = [
    Color(0xFF7A9B7E),
    Color(0xFFB98562),
    Color(0xFF6F8498),
  ];

  @override
  Widget build(BuildContext context) {
    if (observations.isEmpty) return const SizedBox.shrink();
    final shown = observations.take(3).toList();
    final extra = observations.length - shown.length;
    final count = shown.length + (extra > 0 ? 1 : 0);
    const step = 22.0;
    return SizedBox(
      width: 30 + (count - 1) * step,
      height: 30,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: _Dot(shown[i].initials, _colors[i % 3], Colors.white),
            ),
          if (extra > 0)
            Positioned(
              left: shown.length * step,
              child: _Dot('+$extra', const Color(0xFFE9ECE3), AppColors.muted),
            ),
        ],
      ),
    );
  }
}

class ChecklistTile extends StatelessWidget {
  final Checklist checklist;
  final VoidCallback onTap;
  const ChecklistTile({super.key, required this.checklist, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = checklist;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            const IconTile(
              icon: Icons.place_outlined,
              tint: Color(0xFFE6EDE2),
              color: AppColors.sageDark,
              size: 44,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 13, color: AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            '${fmtDate(c.date)}  ·  ${c.speciesCount} species',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.muted),
                          ),
                        ],
                      ),
                      if (c.isEbird)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCE8E4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'eBird',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF3F6B5E),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AvatarStack(observations: checklist.observations),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet with the full species list for one checklist.
void showChecklistSheet(BuildContext context, Checklist c) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        builder: (context, scroll) {
          final species = [...c.observations]
            ..sort((a, b) => b.count.compareTo(a.count));
          return ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              Text(c.location, style: serif(24)),
              const SizedBox(height: 6),
              Text(
                '${fmtDate(c.date)}  ·  ${c.speciesCount} species  ·  '
                '${c.birdCount} birds'
                '${c.isEbird ? '  ·  eBird' : ''}',
                style: const TextStyle(color: AppColors.muted),
              ),
              if (c.comments.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(c.comments),
              ],
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.border),
              for (final o in species)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.commonName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            if (o.scientificName.isNotEmpty)
                              Text(
                                o.scientificName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text('${o.count}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: sheetContext,
                    builder: (d) => AlertDialog(
                      title: const Text('Delete checklist?'),
                      content: Text('"${c.location}" will be removed.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(d, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && sheetContext.mounted) {
                    await sheetContext.read<AppState>().deleteChecklist(c);
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete checklist'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
