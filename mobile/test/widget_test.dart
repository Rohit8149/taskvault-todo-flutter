import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskvault_mobile/models/task_model.dart';
import 'package:taskvault_mobile/screens/auth_screen.dart';
import 'package:taskvault_mobile/state/app_state.dart';
import 'package:taskvault_mobile/widgets/task_card.dart';

void main() {
  test('TaskModel accurately detects overdue vs upcoming vs completed', () {
    final past = DateTime.now().subtract(const Duration(hours: 3)).toUtc();
    final future = DateTime.now().add(const Duration(hours: 5)).toUtc();

    final overdueTask = TaskModel.fromJson({
      'id': 't1',
      'userId': 'u1',
      'title': 'Overdue task',
      'description': 'Needs urgent fix',
      'priority': 'high',
      'status': 'pending',
      'dueDate': past.toIso8601String(),
      'category': 'Work',
      'isPinned': true,
      'subtasks': [],
    });

    expect(overdueTask.isOverdue, isTrue);
    expect(overdueTask.isUpcoming, isFalse);

    final upcomingTask = TaskModel.fromJson({
      'id': 't2',
      'userId': 'u1',
      'title': 'Upcoming task',
      'priority': 'medium',
      'status': 'pending',
      'dueDate': future.toIso8601String(),
      'subtasks': [],
    });

    expect(upcomingTask.isOverdue, isFalse);
    expect(upcomingTask.isUpcoming, isTrue);

    final completedPastTask = TaskModel.fromJson({
      'id': 't3',
      'userId': 'u1',
      'title': 'Done task',
      'priority': 'low',
      'status': 'completed',
      'dueDate': past.toIso8601String(),
      'subtasks': [],
    });

    expect(completedPastTask.isCompleted, isTrue);
    expect(completedPastTask.isOverdue, isFalse);
  });

  testWidgets('AuthScreen toggles between Sign In and Create Account', (tester) async {
    final appState = AppState();

    await tester.pumpWidget(
      MaterialApp(home: AuthScreen(appState: appState)),
    );

    expect(find.text('TaskVault Mobile'), findsOneWidget);
    expect(find.text('Sign In to My Tasks'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Create Private Account'), findsOneWidget);
  });

  testWidgets('TaskCard displays task metadata and triggers toggle', (tester) async {
    var toggled = false;
    final task = TaskModel(
      id: 't1',
      userId: 'u1',
      title: 'Verify mobile privacy',
      description: 'Scope tasks by userId',
      priority: 'high',
      status: 'pending',
      dueDate: DateTime.now().add(const Duration(days: 1)),
      category: 'Work',
      isPinned: false,
      subtasks: const [
        SubtaskModel(id: 's1', title: 'Check JWT header', completed: true),
      ],
      completedAt: null,
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskCard(
            task: task,
            onToggle: () => toggled = true,
            onTogglePin: () {},
            onToggleSubtask: (_) {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Verify mobile privacy'), findsOneWidget);
    expect(find.text('High Priority'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Subtasks 1/1'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(toggled, isTrue);
  });
}
