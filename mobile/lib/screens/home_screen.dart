import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../state/app_state.dart';
import '../widgets/task_editor_sheet.dart';
import 'overview_tab.dart';
import 'profile_tab.dart';
import 'tasks_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;

  void _openTaskEditor([TaskModel? task]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TaskEditorSheet(
        initialTask: task,
        onSave: (payload) async {
          if (task == null) {
            await widget.appState.createTask(payload);
          } else {
            await widget.appState.updateTask(task.id, payload);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TaskVault',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            if (user != null)
              Text(
                user.email,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle light/dark mode',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.appState.setThemePreference(
              isDark ? 'light' : 'dark',
            ),
          ),
          IconButton(
            tooltip: 'Refresh tasks',
            icon: const Icon(Icons.refresh),
            onPressed: widget.appState.fetchTasks,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          TasksTab(
            appState: widget.appState,
            onCreateTask: () => _openTaskEditor(),
            onEditTask: (task) => _openTaskEditor(task),
          ),
          OverviewTab(
            appState: widget.appState,
            onJumpToOverview: (overviewKey) {
              widget.appState.setOverview(overviewKey);
              setState(() => _tabIndex = 0);
            },
          ),
          ProfileTab(appState: widget.appState),
        ],
      ),
      floatingActionButton: _tabIndex != 2
          ? FloatingActionButton.extended(
              onPressed: () => _openTaskEditor(),
              icon: const Icon(Icons.add),
              label: const Text('New Task'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
