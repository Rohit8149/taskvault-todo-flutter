import 'package:flutter/material.dart';
import '../models/task_model.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onTogglePin,
    required this.onToggleSubtask,
    required this.onEdit,
    required this.onDelete,
  });

  final TaskModel task;
  final VoidCallback onToggle;
  final VoidCallback onTogglePin;
  final void Function(String subtaskId) onToggleSubtask;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color _priorityColor(BuildContext context) {
    switch (task.priority) {
      case 'high':
        return Theme.of(context).colorScheme.error;
      case 'low':
        return Colors.teal;
      default:
        return Colors.amber.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final priorityColor = _priorityColor(context);
    final isOverdue = task.isOverdue;
    final completedSubs = task.subtasks.where((s) => s.completed).length;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isOverdue
              ? scheme.error.withValues(alpha: 0.65)
              : task.isPinned
                  ? scheme.primary.withValues(alpha: 0.55)
                  : scheme.outlineVariant,
          width: isOverdue || task.isPinned ? 1.5 : 1,
        ),
      ),
      child: Opacity(
        opacity: task.isCompleted ? 0.78 : 1,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: task.isCompleted,
                    onChanged: (_) => onToggle(),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  decoration: task.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                          ),
                          if (task.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              task.description,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      task.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 20,
                      color: task.isPinned ? scheme.primary : null,
                    ),
                    tooltip: task.isPinned ? 'Unpin' : 'Pin',
                    onPressed: onTogglePin,
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') onEdit();
                      if (action == 'toggle') onToggle();
                      if (action == 'delete') onDelete();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          task.isCompleted ? 'Reopen Task' : 'Mark Complete',
                        ),
                      ),
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete',
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _BadgeChip(
                    label:
                        '${task.priority[0].toUpperCase()}${task.priority.substring(1)} Priority',
                    color: priorityColor,
                  ),
                  _BadgeChip(
                    icon: Icons.label_outline,
                    label: task.category,
                    color: scheme.secondary,
                  ),
                  if (task.dueDate != null)
                    _BadgeChip(
                      icon: Icons.schedule,
                      label: '${task.formattedDueDate} • ${task.relativeDueLabel}',
                      color: isOverdue
                          ? scheme.error
                          : task.isCompleted
                              ? scheme.onSurfaceVariant
                              : scheme.primary,
                    ),
                  if (task.subtasks.isNotEmpty)
                    _BadgeChip(
                      icon: Icons.checklist,
                      label: 'Subtasks $completedSubs/${task.subtasks.length}',
                      color: scheme.onSurfaceVariant,
                    ),
                ],
              ),
              if (task.subtasks.isNotEmpty) ...[
                const Divider(height: 18),
                ...task.subtasks.map(
                  (sub) => InkWell(
                    onTap: () => onToggleSubtask(sub.id),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 28,
                            width: 28,
                            child: Checkbox(
                              value: sub.completed,
                              onChanged: (_) => onToggleSubtask(sub.id),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              sub.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                decoration: sub.completed
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: sub.completed
                                    ? scheme.onSurfaceVariant
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    this.icon,
    required this.label,
    required this.color,
  });

  final IconData? icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
