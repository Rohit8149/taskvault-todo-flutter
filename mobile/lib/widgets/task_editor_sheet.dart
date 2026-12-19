import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';

class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.initialTask,
    required this.onSave,
  });

  final TaskModel? initialTask;
  final Future<void> Function(Map<String, dynamic> payload) onSave;

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  static const _categoryPresets = [
    'General',
    'Work',
    'Study',
    'Personal',
    'Health',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _categoryController;
  final _subtaskInputController = TextEditingController();

  late String _priority;
  DateTime? _dueDate;
  late bool _isPinned;
  late List<SubtaskModel> _subtasks;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTask;
    _titleController = TextEditingController(text: t?.title ?? '');
    _descController = TextEditingController(text: t?.description ?? '');
    _categoryController = TextEditingController(text: t?.category ?? 'General');
    _priority = t?.priority ?? 'medium';
    _dueDate = t?.dueDate;
    _isPinned = t?.isPinned ?? false;
    _subtasks = List<SubtaskModel>.from(t?.subtasks ?? const []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _categoryController.dispose();
    _subtaskInputController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final base = _dueDate ?? DateTime.now().add(const Duration(hours: 2));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _dueDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _applyPreset(String preset) {
    final now = DateTime.now();
    DateTime next;
    if (preset == 'next6pm') {
      next = DateTime(now.year, now.month, now.day, 18, 0);
      if (next.isBefore(now)) {
        next = next.add(const Duration(days: 1));
      }
    } else if (preset == 'tomorrow9am') {
      final tmrw = now.add(const Duration(days: 1));
      next = DateTime(tmrw.year, tmrw.month, tmrw.day, 9, 0);
    } else {
      final wk = now.add(const Duration(days: 7));
      next = DateTime(wk.year, wk.month, wk.day, 10, 0);
    }
    setState(() => _dueDate = next);
  }

  void _addSubtask() {
    final text = _subtaskInputController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(SubtaskModel(id: '', title: text, completed: false));
      _subtaskInputController.clear();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.onSave({
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'priority': _priority,
        'category': _categoryController.text.trim().isEmpty
            ? 'General'
            : _categoryController.text.trim(),
        'dueDate': _dueDate?.toUtc().toIso8601String(),
        'isPinned': _isPinned,
        'subtasks': _subtasks.map((s) => s.toPayload()).toList(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing ? 'Edit Personal Task' : 'Create Personal Task',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Task title is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Priority',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'low', label: Text('Low')),
                  ButtonSegment(value: 'medium', label: Text('Medium')),
                  ButtonSegment(value: 'high', label: Text('High')),
                ],
                selected: {_priority},
                onSelectionChanged: (sel) =>
                    setState(() => _priority = sel.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: _categoryPresets
                    .map(
                      (cat) => ActionChip(
                        label: Text(cat),
                        onPressed: () =>
                            setState(() => _categoryController.text = cat),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text(
                  _dueDate == null
                      ? 'No due date set'
                      : DateFormat('EEE, MMM d yyyy • h:mm a')
                          .format(_dueDate!),
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: _pickDateTime,
                      child: const Text('Pick'),
                    ),
                    if (_dueDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _dueDate = null),
                      ),
                  ],
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Next 6 PM'),
                    onPressed: () => _applyPreset('next6pm'),
                  ),
                  ActionChip(
                    label: const Text('Tomorrow 9 AM'),
                    onPressed: () => _applyPreset('tomorrow9am'),
                  ),
                  ActionChip(
                    label: const Text('Next Week'),
                    onPressed: () => _applyPreset('nextWeek'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _subtaskInputController,
                      onSubmitted: (_) => _addSubtask(),
                      decoration: const InputDecoration(
                        labelText: 'Add checklist subtask',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _addSubtask,
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (_subtasks.isNotEmpty) ...[
                const SizedBox(height: 8),
                ...List.generate(_subtasks.length, (index) {
                  final sub = _subtasks[index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Checkbox(
                      value: sub.completed,
                      onChanged: (val) => setState(() {
                        _subtasks[index] = SubtaskModel(
                          id: sub.id,
                          title: sub.title,
                          completed: val ?? false,
                        );
                      }),
                    ),
                    title: Text(sub.title),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () =>
                          setState(() => _subtasks.removeAt(index)),
                    ),
                  );
                }),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin task to top'),
                value: _isPinned,
                onChanged: (v) => setState(() => _isPinned = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _saving
                        ? 'Saving...'
                        : _isEditing
                            ? 'Save Changes'
                            : 'Create Task',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
