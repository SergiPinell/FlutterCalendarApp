import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';
import '../models/category.dart' as cat;

class EventModal extends StatefulWidget {
  final DateTime initialDate;
  final CalendarEvent? event;
  final List<cat.Category> categories;
  final Future<void> Function(Map<String, dynamic>) onSave;
  final Future<void> Function()? onDelete;

  const EventModal({
    super.key,
    required this.initialDate,
    this.event,
    required this.categories,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<EventModal> createState() => _EventModalState();
}

class _EventModalState extends State<EventModal> {
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late TextEditingController _locationController;
  bool _allDay = false;
  late DateTime _startDate;
  late TimeOfDay _startTime;
  late DateTime _endDate;
  late TimeOfDay _endTime;
  String? _categoryId;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _titleController = TextEditingController(text: e?.title ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _locationController = TextEditingController(text: e?.location ?? '');

    if (e != null) {
      _allDay = e.allDay;
      _startDate = e.startAt.toDate();
      _startTime = TimeOfDay.fromDateTime(e.startAt.toDate());
      _endDate = e.endAt.toDate();
      _endTime = TimeOfDay.fromDateTime(e.endAt.toDate());
      _categoryId = e.categoryId;
    } else {
      _startDate = widget.initialDate;
      _startTime = TimeOfDay.now();
      _endDate = widget.initialDate;
      _endTime = TimeOfDay.now();
    }
  }

  Future<void> _save() async {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Title is required');
      return;
    }

    DateTime startDt;
    DateTime endDt;

    if (_allDay) {
      startDt = DateTime(_startDate.year, _startDate.month, _startDate.day);
      endDt = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    } else {
      startDt = DateTime(_startDate.year, _startDate.month, _startDate.day,
          _startTime.hour, _startTime.minute);
      endDt = DateTime(_endDate.year, _endDate.month, _endDate.day,
          _endTime.hour, _endTime.minute);
    }

    if (endDt.isBefore(startDt)) {
      setState(() => _error = 'End must be after start');
      return;
    }

    await widget.onSave({
      'title': _titleController.text.trim(),
      'notes': _notesController.text,
      'location': _locationController.text,
      'allDay': _allDay,
      'categoryId': _categoryId,
      'startAt': Timestamp.fromDate(startDt),
      'endAt': Timestamp.fromDate(endDt),
    });

    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.event != null;
    final dateFmt = DateFormat('MMM d, yyyy');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                child: Row(
                  children: [
                    Text(isEdit ? 'Edit Event' : 'New Event',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Title *', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _locationController,
                      decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      value: _categoryId,
                      decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('No Category')),
                        ...widget.categories.map((c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name))),
                      ],
                      onChanged: (val) => setState(() => _categoryId = val),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('All Day'),
                      value: _allDay,
                      onChanged: (val) => setState(() => _allDay = val),
                      contentPadding: EdgeInsets.zero,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pickDate(true),
                            child: Text('Start: ${dateFmt.format(_startDate)}'),
                          ),
                        ),
                        if (!_allDay) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _pickTime(true),
                            child: Text(_startTime.format(context)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pickDate(false),
                            child: Text('End: ${dateFmt.format(_endDate)}'),
                          ),
                        ),
                        if (!_allDay) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _pickTime(false),
                            child: Text(_endTime.format(context)),
                          ),
                        ],
                      ],
                    ),
                    if (_error.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(_error, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(onPressed: _save, child: const Text('Save')),
                    ),
                    if (isEdit && widget.onDelete != null) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete Event'),
                                content: const Text('Are you sure? This cannot be undone.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              await widget.onDelete!();
                              if (mounted) Navigator.pop(context);
                            }
                          },
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('Delete Event'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
