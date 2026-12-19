import 'package:flutter/material.dart';
import '../state/app_state.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({
    super.key,
    required this.appState,
    required this.onJumpToOverview,
  });

  final AppState appState;
  final void Function(String overviewKey) onJumpToOverview;

  @override
  Widget build(BuildContext context) {
    final counts = appState.counts;
    final user = appState.user;
    final scheme = Theme.of(context).colorScheme;
    final dailyGoal = user?.dailyGoal ?? 5;
    final goalProgress = (counts.completedToday / dailyGoal).clamp(0.0, 1.0);

    return RefreshIndicator(
      onRefresh: appState.fetchTasks,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          Text(
            'Personal Productivity Overview',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap any category card to filter your tasks immediately.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.55,
            children: [
              _MetricCard(
                label: 'Pending',
                value: counts.pending,
                icon: Icons.pending_actions,
                color: scheme.primary,
                onTap: () => onJumpToOverview('pending'),
              ),
              _MetricCard(
                label: 'Completed',
                value: counts.completed,
                icon: Icons.check_circle_outline,
                color: Colors.teal,
                onTap: () => onJumpToOverview('completed'),
              ),
              _MetricCard(
                label: 'Overdue',
                value: counts.overdue,
                icon: Icons.warning_amber_rounded,
                color: scheme.error,
                onTap: () => onJumpToOverview('overdue'),
              ),
              _MetricCard(
                label: 'Upcoming',
                value: counts.upcoming,
                icon: Icons.calendar_month,
                color: Colors.indigo,
                onTap: () => onJumpToOverview('upcoming'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Overall Completion',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${counts.completionRate}% (${counts.completed}/${counts.total})',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: counts.total == 0
                        ? 0
                        : counts.completed / counts.total,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daily Task Goal',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text('${counts.completedToday}/$dailyGoal today'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: goalProgress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.today),
                  title: const Text('Due Today'),
                  trailing: Text(
                    '${counts.dueToday}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.priority_high, color: scheme.error),
                  title: const Text('High-Priority Pending'),
                  trailing: Text(
                    '${counts.highPriorityPending}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          if (counts.completed > 0) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final deleted = await appState.clearCompleted();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Cleared $deleted completed task(s)'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.cleaning_services_outlined),
              label: Text('Clear ${counts.completed} Completed Task(s)'),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Icon(icon, color: color, size: 20),
                ],
              ),
              Text(
                '$value',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
