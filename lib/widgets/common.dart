import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const AppCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class Eyebrow extends StatelessWidget {
  final String text;
  const Eyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
        color: AppColors.accent,
      ),
    );
  }
}

/// Scrollable, centered page body (max 900px wide on tablets).
class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final side = math.max(20.0, (c.maxWidth - 900) / 2);
      return ListView(
        padding: EdgeInsets.fromLTRB(side, 24, side, 110),
        children: children,
      );
    });
  }
}

class AddChecklistButton extends StatelessWidget {
  final VoidCallback onPressed;
  const AddChecklistButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add),
      label: const Text('Add checklist'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        elevation: 4,
        shadowColor: AppColors.accent.withOpacity(0.4),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final VoidCallback onAdd;

  const PageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(eyebrow),
              const SizedBox(height: 6),
              Text(title, style: serif(30)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 14)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        AddChecklistButton(onPressed: onAdd),
      ],
    );
  }
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final Color color;
  final double size;

  const IconTile({
    super.key,
    required this.icon,
    required this.tint,
    required this.color,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final Color color;
  final int value;
  final String label;

  const StatCard({
    super.key,
    required this.icon,
    required this.tint,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon: icon, tint: tint, color: color),
            const SizedBox(height: 18),
            Text('$value',
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// The 2x2 stat cards: unique species, birds counted, checklists, hotspots.
class StatGrid extends StatelessWidget {
  final AppState state;
  const StatGrid({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(children: [
          Expanded(
            child: StatCard(
              icon: Icons.flutter_dash,
              tint: AppColors.sage,
              color: AppColors.sageDark,
              value: state.uniqueSpecies,
              label: 'Unique species',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              icon: Icons.track_changes,
              tint: const Color(0xFFF3E4D6),
              color: AppColors.accent,
              value: state.totalBirds,
              label: 'Birds counted',
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: StatCard(
              icon: Icons.format_list_bulleted,
              tint: const Color(0xFFDDE8EE),
              color: const Color(0xFF5B7F95),
              value: state.checklists.length,
              label: 'Checklists',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              icon: Icons.place_outlined,
              tint: const Color(0xFFE8E0EE),
              color: const Color(0xFF7A6B8C),
              value: state.hotspotCount,
              label: 'Hotspots',
            ),
          ),
        ]),
      ],
    );
  }
}
