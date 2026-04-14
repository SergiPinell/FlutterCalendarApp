import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../models/category.dart' as cat;
import '../services/auth_service.dart';
import '../services/event_service.dart';
import '../services/category_service.dart';
import '../services/holiday_service.dart';
import '../widgets/event_modal.dart';

class DayPage extends StatefulWidget {
  final DateTime date;
  const DayPage({super.key, required this.date});

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  final _eventService = EventService();
  final _categoryService = CategoryService();
  final _holidayService = HolidayService();
  List<Holiday> _dayHolidays = [];

  @override
  void initState() {
    super.initState();
    _loadHolidays();
  }

  Future<void> _loadHolidays() async {
    final all = await _holidayService.getHolidays(widget.date.year);
    final dayStr = DateFormat('yyyy-MM-dd').format(widget.date);
    if (mounted) {
      setState(() => _dayHolidays = all.where((h) => h.date == dayStr).toList());
    }
  }

  Color _parseColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  void _openEventModal({CalendarEvent? event}) {
    final auth = context.read<AuthService>();
    final user = auth.currentUser!;

    showDialog(
      context: context,
      builder: (ctx) => StreamBuilder<List<cat.Category>>(
        stream: _categoryService.getCategories(user.uid),
        builder: (context, snap) {
          final categories = snap.data ?? [];
          return EventModal(
            initialDate: widget.date,
            event: event,
            categories: categories,
            onSave: (data) => event == null
                ? _eventService.addEvent(user.uid, data)
                : _eventService.updateEvent(event.id, data),
            onDelete: event != null ? () => _eventService.deleteEvent(event.id) : null,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.currentUser!;
    final start = DateTime(widget.date.year, widget.date.month, widget.date.day);
    final end = DateTime(widget.date.year, widget.date.month, widget.date.day, 23, 59, 59);

    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('EEEE, MMMM d, yyyy').format(widget.date)),
      ),
      body: StreamBuilder<List<cat.Category>>(
        stream: _categoryService.getCategories(user.uid),
        builder: (context, catSnap) {
          final categories = catSnap.data ?? [];
          final categoryMap = {for (var c in categories) c.id: c};

          return StreamBuilder<List<CalendarEvent>>(
            stream: _eventService.getEvents(user.uid, start, end),
            builder: (context, eventSnap) {
              final events = eventSnap.data ?? [];

              return Column(
                children: [
                  ..._dayHolidays.map((h) => Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8F5E9),
                      border: Border(bottom: BorderSide(color: Color(0xFFA5D6A7))),
                    ),
                    child: Row(
                      children: [
                        const Text('\u{1F1FA}\u{1F1F8} ', style: TextStyle(fontSize: 14)),
                        Expanded(
                          child: Text(h.name,
                              style: const TextStyle(
                                  color: Color(0xFF2E7D32), fontSize: 14, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  )),
                  if (events.isEmpty)
                    Expanded(
                      child: Center(
                        child: Text('No events \u2014 tap + to add one',
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: events.length,
                        itemBuilder: (context, index) {
                          final event = events[index];
                          final color = _parseColor(
                              categoryMap[event.categoryId]?.color ?? '#3880ff');

                          return ListTile(
                            leading: Container(
                              width: 4,
                              height: 48,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            title: Text(event.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: event.notes.isNotEmpty ? Text(event.notes) : null,
                            trailing: Text(
                              event.allDay
                                  ? 'All day'
                                  : DateFormat('h:mm a').format(event.startAt.toDate()),
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                            ),
                            onTap: () => _openEventModal(event: event),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEventModal(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
