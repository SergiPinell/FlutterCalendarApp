import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../models/category.dart' as cat;
import '../services/auth_service.dart';
import '../services/event_service.dart';
import '../services/category_service.dart';
import '../services/holiday_service.dart';
import '../widgets/sidebar.dart';
import 'day_page.dart';

class MonthPage extends StatefulWidget {
  const MonthPage({super.key});

  @override
  State<MonthPage> createState() => _MonthPageState();
}

class _MonthPageState extends State<MonthPage> {
  late DateTime _month;
  final _eventService = EventService();
  final _categoryService = CategoryService();
  final _holidayService = HolidayService();
  final Set<String> _hiddenCategoryIds = {};
  List<Holiday> _holidays = [];
  bool _sidebarOpen = false;
  static const _uncategorizedId = '__none__';
  static const _holidaysId = '__holidays__';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _loadHolidays();
  }

  Future<void> _loadHolidays() async {
    final holidays = await _holidayService.getHolidays(_month.year);
    if (mounted) setState(() => _holidays = holidays);
  }

  void _prevMonth() {
    setState(() => _month = DateTime(_month.year, _month.month - 1));
    _loadHolidays();
  }

  void _nextMonth() {
    setState(() => _month = DateTime(_month.year, _month.month + 1));
    _loadHolidays();
  }

  List<DateTime> _buildGrid() {
    final first = DateTime(_month.year, _month.month, 1);
    final startOffset = first.weekday % 7;
    final gridStart = first.subtract(Duration(days: startOffset));
    final last = DateTime(_month.year, _month.month + 1, 0);
    final endWeekday = last.weekday % 7;
    final gridEnd = last.add(Duration(days: 6 - endWeekday));
    final days = <DateTime>[];
    var d = gridStart;
    while (!d.isAfter(gridEnd)) {
      days.add(d);
      d = d.add(const Duration(days: 1));
    }
    return days;
  }

  List<CalendarEvent> _eventsOnDay(List<CalendarEvent> events, DateTime day) {
    return events.where((e) {
      final ed = e.startAt.toDate();
      return ed.year == day.year && ed.month == day.month && ed.day == day.day;
    }).toList();
  }

  List<Holiday> _holidaysOnDay(DateTime day) {
    final dayStr = DateFormat('yyyy-MM-dd').format(day);
    return _holidays.where((h) => h.date == dayStr).toList();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.currentUser!;
    final monthStart = DateTime(_month.year, _month.month, 1);
    final monthEnd = DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);
    final days = _buildGrid();
    final rowCount = days.length ~/ 7;
    final today = DateTime.now();
    final showHolidays = !_hiddenCategoryIds.contains(_holidaysId);

    return Scaffold(
      appBar: AppBar(
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => setState(() => _sidebarOpen = !_sidebarOpen),
              )
            : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.chevron_left), onPressed: _prevMonth),
            Text(DateFormat('MMMM yyyy').format(_month)),
            IconButton(icon: const Icon(Icons.chevron_right), onPressed: _nextMonth),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => auth.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<List<cat.Category>>(
        stream: _categoryService.getCategories(user.uid),
        builder: (context, catSnap) {
          final categories = catSnap.data ?? [];
          final categoryMap = {for (var c in categories) c.id: c};

          return StreamBuilder<List<CalendarEvent>>(
            stream: _eventService.getEvents(user.uid, monthStart, monthEnd),
            builder: (context, eventSnap) {
              final allEvents = eventSnap.data ?? [];
              final visibleEvents = allEvents.where((e) {
                if (e.categoryId == null) return !_hiddenCategoryIds.contains(_uncategorizedId);
                return !_hiddenCategoryIds.contains(e.categoryId);
              }).toList();

              return Row(
                children: [
                  CalendarSidebar(
                    user: user,
                    categories: categories,
                    hiddenCategoryIds: _hiddenCategoryIds,
                    onToggleCategory: (id) => setState(() {
                      if (_hiddenCategoryIds.contains(id)) {
                        _hiddenCategoryIds.remove(id);
                      } else {
                        _hiddenCategoryIds.add(id);
                      }
                    }),
                    categoryService: _categoryService,
                    isOpen: _sidebarOpen,
                    onClose: () => setState(() => _sidebarOpen = false),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
                          ),
                          child: Row(
                            children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                                .map((d) => Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        child: Text(d,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.grey.shade600,
                                            )),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Column(
                                children: List.generate(rowCount, (row) {
                                  return Expanded(
                                    child: Row(
                                      children: List.generate(7, (col) {
                                        final day = days[row * 7 + col];
                                        final isCurrentMonth = day.month == _month.month;
                                        final isToday = day.year == today.year &&
                                            day.month == today.month &&
                                            day.day == today.day;
                                        final dayEvents = _eventsOnDay(visibleEvents, day);
                                        final dayHolidays = showHolidays ? _holidaysOnDay(day) : <Holiday>[];
                                        final visible = dayEvents.take(2).toList();
                                        final overflow = dayEvents.length - visible.length;

                                        return Expanded(
                                          child: GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => DayPage(date: day),
                                                ),
                                              );
                                            },
                                            child: Container(
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  right: BorderSide(color: Colors.grey.shade200, width: 0.5),
                                                  bottom: BorderSide(color: Colors.grey.shade200, width: 0.5),
                                                ),
                                                color: Colors.white,
                                              ),
                                              padding: const EdgeInsets.all(4),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Center(
                                                    child: Container(
                                                      width: 26,
                                                      height: 26,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: isToday
                                                            ? Theme.of(context).colorScheme.primary
                                                            : null,
                                                      ),
                                                      alignment: Alignment.center,
                                                      child: Text(
                                                        '${day.day}',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                                                          color: isToday
                                                              ? Colors.white
                                                              : isCurrentMonth
                                                                  ? null
                                                                  : Colors.grey.shade400,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  ...dayHolidays.take(1).map((h) => Container(
                                                    margin: const EdgeInsets.only(top: 2),
                                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                                    decoration: BoxDecoration(
                                                      border: Border.all(color: const Color(0xFFA5D6A7)),
                                                      borderRadius: BorderRadius.circular(3),
                                                    ),
                                                    child: Text(
                                                      h.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(color: Color(0xFF2E7D32), fontSize: 9),
                                                    ),
                                                  )),
                                                  ...visible.map((e) {
                                                    final color = _parseColor(
                                                        categoryMap[e.categoryId]?.color ?? '#3880ff');
                                                    return Container(
                                                      margin: const EdgeInsets.only(top: 2),
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 4, vertical: 1),
                                                      decoration: BoxDecoration(
                                                        color: color,
                                                        borderRadius: BorderRadius.circular(3),
                                                      ),
                                                      child: Text(
                                                        e.title,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                            color: Colors.white, fontSize: 10),
                                                      ),
                                                    );
                                                  }),
                                                  if (overflow > 0)
                                                    Padding(
                                                      padding: const EdgeInsets.only(top: 1),
                                                      child: Text('+$overflow more',
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              color: Colors.grey.shade600)),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Color _parseColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }
}
