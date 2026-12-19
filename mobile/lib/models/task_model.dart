import 'package:intl/intl.dart';

class SubtaskModel {
  const SubtaskModel({
    required this.id,
    required this.title,
    required this.completed,
  });

  final String id;
  final String title;
  final bool completed;

  factory SubtaskModel.fromJson(Map<String, dynamic> json) {
    return SubtaskModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      completed: json['completed'] == true,
    );
  }

  Map<String, dynamic> toPayload() => {
        'title': title,
        'completed': completed,
      };
}

class TaskModel {
  const TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.dueDate,
    required this.category,
    required this.isPinned,
    required this.subtasks,
    required this.completedAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final String priority;
  final String status;
  final DateTime? dueDate;
  final String category;
  final bool isPinned;
  final List<SubtaskModel> subtasks;
  final DateTime? completedAt;
  final DateTime? createdAt;

  bool get isCompleted => status == 'completed';

  bool get isOverdue =>
      !isCompleted && dueDate != null && dueDate!.isBefore(DateTime.now());

  bool get isUpcoming =>
      !isCompleted && dueDate != null && !dueDate!.isBefore(DateTime.now());

  String get formattedDueDate {
    if (dueDate == null) return 'No due date';
    return DateFormat('MMM d, yyyy • h:mm a').format(dueDate!);
  }

  String get relativeDueLabel {
    if (dueDate == null) return 'No due date';
    if (isCompleted) return formattedDueDate;

    final diff = dueDate!.difference(DateTime.now());
    final mins = diff.inMinutes;

    if (mins < 0) {
      final absM = mins.abs();
      if (absM < 60) return 'Overdue ${absM}m';
      final absH = (absM / 60).round();
      if (absH < 24) return 'Overdue ${absH}h';
      final absD = (absH / 24).round();
      return 'Overdue ${absD}d';
    }

    if (mins < 60) return 'Due in ${mins}m';
    final hours = (mins / 60).round();
    if (hours < 24) return 'Due in ${hours}h';
    final days = (hours / 24).round();
    return 'In ${days}d';
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final rawSubs = (json['subtasks'] as List<dynamic>?) ?? const [];
    return TaskModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      priority: (json['priority'] ?? 'medium').toString(),
      status: (json['status'] ?? 'pending').toString(),
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'].toString())?.toLocal()
          : null,
      category: (json['category'] ?? 'General').toString(),
      isPinned: json['isPinned'] == true,
      subtasks: rawSubs
          .whereType<Map<String, dynamic>>()
          .map(SubtaskModel.fromJson)
          .toList(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())?.toLocal()
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal()
          : null,
    );
  }
}

class TaskCounts {
  const TaskCounts({
    this.total = 0,
    this.pending = 0,
    this.completed = 0,
    this.overdue = 0,
    this.upcoming = 0,
    this.dueToday = 0,
    this.completedToday = 0,
    this.highPriorityPending = 0,
    this.completionRate = 0,
  });

  final int total;
  final int pending;
  final int completed;
  final int overdue;
  final int upcoming;
  final int dueToday;
  final int completedToday;
  final int highPriorityPending;
  final int completionRate;

  factory TaskCounts.fromJson(Map<String, dynamic> json) {
    return TaskCounts(
      total: (json['total'] as num?)?.toInt() ?? 0,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      overdue: (json['overdue'] as num?)?.toInt() ?? 0,
      upcoming: (json['upcoming'] as num?)?.toInt() ?? 0,
      dueToday: (json['dueToday'] as num?)?.toInt() ?? 0,
      completedToday: (json['completedToday'] as num?)?.toInt() ?? 0,
      highPriorityPending: (json['highPriorityPending'] as num?)?.toInt() ?? 0,
      completionRate: (json['completionRate'] as num?)?.toInt() ?? 0,
    );
  }
}
