import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../state/app_state.dart';
import '../widgets/task_card.dart';

class TasksTab extends StatefulWidget {
  const TasksTab({
    super.key,
    required this.appState,
    required this.onCreateTask,
    required this.onEditTask,
  });

  final AppState appState;
  final VoidCallback onCreateTask;
  final void Function(TaskModel task) onEditTask;

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Delete "${task.title}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.appState.deleteTask(task.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final counts = state.counts;

    final overviewChips = [
      ('all', 'All (${counts.total})'),
      ('pending', 'Pending (${counts.pending})'),
      ('completed', 'Completed (${counts.completed})'),
      ('overdue', 'Overdue (${counts.overdue})'),
      ('upcoming', 'Upcoming (${counts.upcoming})'),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: state.setSearch,
            decoration: InputDecoration(
              hintText: 'Search your private tasks...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: state.search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        state.setSearch('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: overviewChips.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final (key, label) = overviewChips[idx];
              return ChoiceChip(
                label: Text(label),
                selected: state.overview == key,
                onSelected: (_) => state.setOverview(key),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: state.priority,
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                  ],
                  onChanged: (v) {
                    if (v != null) state.setPriority(v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: state.categories.contains(state.category) ||
                          state.category == 'all'
                      ? state.category
                      : 'all',
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('All')),
                    ...state.categories.map(
                      (c) => DropdownMenuItem(value: c, child: Text(c)),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) state.setCategory(v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Sort tasks',
                icon: const Icon(Icons.sort),
                onSelected: state.setSort,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'dueAsc', child: Text('Earliest Due')),
                  PopupMenuItem(value: 'dueDesc', child: Text('Latest Due')),
                  PopupMenuItem(value: 'priority', child: Text('Priority')),
                  PopupMenuItem(value: 'newest', child: Text('Newest')),
                ],
              ),
            ],
          ),
        ),
        if (state.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: MaterialBanner(
              content: Text(state.errorMessage!),
              actions: [
                TextButton(
                  onPressed: state.fetchTasks,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: state.fetchTasks,
            child: state.loadingTasks && state.tasks.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.tasks.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(32),
                        children: [
                          const SizedBox(height: 40),
                          Icon(
                            Icons.task_alt_rounded,
                            size: 56,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No tasks match this view',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            counts.total == 0
                                ? 'Tap + New Task below to create your first private task.'
                                : 'Try switching overview chips or clearing filters.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: FilledButton.icon(
                              onPressed: widget.onCreateTask,
                              icon: const Icon(Icons.add),
                              label: const Text('Create Task'),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: state.tasks.length,
                        itemBuilder: (_, index) {
                          final task = state.tasks[index];
                          return TaskCard(
                            task: task,
                            onToggle: () async {
                              await state.toggleTask(task);
                            },
                            onTogglePin: () async {
                              await state.togglePin(task);
                            },
                            onToggleSubtask: (subId) async {
                              await state.toggleSubtask(task.id, subId);
                            },
                            onEdit: () => widget.onEditTask(task),
                            onDelete: () => _confirmDelete(task),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}
