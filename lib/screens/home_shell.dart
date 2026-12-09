import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';
import '../utils.dart';
import 'add_checklist_screen.dart';
import 'checklists_screen.dart';
import 'overview_screen.dart';
import 'profile_screen.dart';

/// The signed-in app: header + three tabs (Overview, Checklists, Profile).
class HomeShell extends StatefulWidget {
  final User user;
  const HomeShell({super.key, required this.user});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<AppState>().loadFor(widget.user.uid);
    });
  }

  void _openAdd() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddChecklistScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _AppHeader(user: widget.user),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  OverviewScreen(
                    onAdd: _openAdd,
                    onViewAll: () => setState(() => _index = 1),
                  ),
                  ChecklistsScreen(onAdd: _openAdd),
                  ProfileScreen(user: widget.user, onAdd: _openAdd),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAdd,
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.format_list_bulleted),
            selectedIcon: Icon(Icons.format_list_bulleted_rounded),
            label: 'Checklists',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _AppHeader extends StatelessWidget {
  final User user;
  const _AppHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = nameOf(user);
    final wide = MediaQuery.of(context).size.width >= 640;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.flutter_dash,
                color: AppColors.sageDark, size: 22),
          ),
          const SizedBox(width: 12),
          const Text('Flock',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const Spacer(),
          if (s.isSample)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8E3DA),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                wide ? 'Sample dashboard' : 'Sample',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No new notifications')),
            ),
          ),
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.sand,
            child: Text(initialsOf(name),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
          ),
          if (wide) ...[
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                Text(s.isSample ? 'Preview mode' : 'Birder',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
