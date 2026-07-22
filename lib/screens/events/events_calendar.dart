import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/responsive.dart';
import '../../models/event.dart';
import '../../services/event_service.dart';
import '../../widgets/shared/empty_state.dart';
import '../../widgets/shared/loading_shimmer.dart';
import 'event_detail.dart';
import 'add_event.dart';

class EventsCalendarScreen extends StatefulWidget {
  const EventsCalendarScreen({super.key});

  @override
  State<EventsCalendarScreen> createState() => _EventsCalendarScreenState();
}

class _EventsCalendarScreenState extends State<EventsCalendarScreen> {
  static const _categories = [
    'All',
    'Meetup',
    'Adoption',
    'Vaccination',
    'Workshop',
    'Competition'
  ];

  List<Event> _all = [];
  final Map<DateTime, List<Event>> _byDay = {};
  bool _loading = true;
  String _category = 'All';

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _format = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final events =
          await EventService.getEvents(category: _category == 'All' ? null : _category);
      if (!mounted) return;
      _byDay.clear();
      for (final e in events) {
        (_byDay[_dayKey(e.eventDate)] ??= []).add(e);
      }
      setState(() {
        _all = events;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load events: $e')));
    }
  }

  List<Event> _eventsForDay(DateTime day) => _byDay[_dayKey(day)] ?? [];

  List<Event> get _visibleList {
    if (_selectedDay != null) return _eventsForDay(_selectedDay!);
    // No day selected → all upcoming (soonest first), then past.
    final upcoming = _all.where((e) => !e.isPast).toList();
    return upcoming.isNotEmpty ? upcoming : _all;
  }

  Future<void> _addEvent() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddEventScreen()),
    );
    if (created == true) _load();
  }

  void _openEvent(Event e) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EventDetailScreen(event: e)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isWide = context.isWide;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Pet Events',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEvent,
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add),
        label: const Text('Create'),
      ),
      body: MaxWidthContainer(
        child: _loading
            ? _buildLoading()
            : (isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            _categoryChips(),
                            _calendar(),
                          ],
                        ),
                      ),
                      Expanded(flex: 4, child: _listPane()),
                    ],
                  )
                : Column(
                    children: [
                      _categoryChips(),
                      _calendar(),
                      const Divider(height: 1),
                      Expanded(child: _listPane()),
                    ],
                  )),
      ),
    );
  }

  Widget _buildLoading() => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LoadingBox(height: 90, radius: 15),
        ),
      );

  Widget _categoryChips() => SizedBox(
        height: 46,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          itemCount: _categories.length,
          itemBuilder: (_, i) {
            final c = _categories[i];
            final selected = c == _category;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(c),
                selected: selected,
                selectedColor: Colors.teal,
                labelStyle: TextStyle(
                    color: selected ? Colors.white : null,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal),
                onSelected: (_) {
                  setState(() => _category = c);
                  _load();
                },
              ),
            );
          },
        ),
      );

  Widget _calendar() {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: TableCalendar<Event>(
          firstDay: DateTime.utc(2024, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: _focusedDay,
          calendarFormat: _format,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          eventLoader: _eventsForDay,
          startingDayOfWeek: StartingDayOfWeek.monday,
          availableCalendarFormats: const {
            CalendarFormat.month: 'Month',
            CalendarFormat.twoWeeks: '2 weeks',
            CalendarFormat.week: 'Week',
          },
          onDaySelected: (selected, focused) {
            setState(() {
              _selectedDay = isSameDay(_selectedDay, selected) ? null : selected;
              _focusedDay = focused;
            });
          },
          onFormatChanged: (f) => setState(() => _format = f),
          onPageChanged: (focused) => _focusedDay = focused,
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
                color: Colors.teal.withAlpha(120), shape: BoxShape.circle),
            selectedDecoration: const BoxDecoration(
                color: Colors.teal, shape: BoxShape.circle),
            markerDecoration:
                const BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
            markersMaxCount: 3,
            weekendTextStyle:
                TextStyle(color: theme.textTheme.bodyMedium?.color),
            defaultTextStyle:
                TextStyle(color: theme.textTheme.bodyLarge?.color ?? Colors.black),
            outsideTextStyle: TextStyle(color: theme.disabledColor),
          ),
          headerStyle: HeaderStyle(
            formatButtonDecoration: BoxDecoration(
              border: Border.all(color: Colors.teal),
              borderRadius: BorderRadius.circular(12),
            ),
            formatButtonTextStyle: const TextStyle(color: Colors.teal),
            titleTextStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color),
          ),
        ),
      ),
    );
  }

  Widget _listPane() {
    final theme = Theme.of(context);
    final list = _visibleList;
    final headerText = _selectedDay != null
        ? 'Events on ${_selectedDay!.day}/${_selectedDay!.month}/${_selectedDay!.year}'
        : 'Upcoming events';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(headerText,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.textTheme.titleLarge?.color)),
              ),
              if (_selectedDay != null)
                TextButton(
                  onPressed: () => setState(() => _selectedDay = null),
                  child: const Text('Clear',
                      style: TextStyle(color: Colors.teal)),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const EmptyState(
                  icon: Icons.event_busy,
                  title: 'No events',
                  subtitle: 'Tap Create to add an event')
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _EventTile(
                      event: list[i], onTap: () => _openEvent(list[i])),
                ),
        ),
      ],
    );
  }
}

class _EventTile extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  const _EventTile({required this.event, required this.onTap});

  static const _catColors = {
    'Meetup': Colors.purple,
    'Adoption': Colors.orange,
    'Vaccination': Colors.red,
    'Workshop': Colors.blue,
    'Competition': Colors.green,
  };

  String _fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final ampm = d.hour < 12 ? 'AM' : 'PM';
    final min = d.minute.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} · $h:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _catColors[event.category] ?? Colors.teal;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(12)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${event.eventDate.day}',
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 18)),
              Text(
                  [
                    'JAN','FEB','MAR','APR','MAY','JUN',
                    'JUL','AUG','SEP','OCT','NOV','DEC'
                  ][event.eventDate.month - 1],
                  style: TextStyle(color: color, fontSize: 10)),
            ],
          ),
        ),
        title: Text(event.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(_fmt(event.eventDate),
                style: TextStyle(
                    color: theme.textTheme.bodySmall?.color, fontSize: 12)),
            if (event.locationArea != null &&
                event.locationArea!.isNotEmpty)
              Row(children: [
                const Icon(Icons.location_on, size: 12, color: Colors.grey),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(event.locationArea!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: theme.textTheme.bodySmall?.color,
                          fontSize: 12)),
                ),
              ]),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(8)),
          child: Text(event.category,
              style: TextStyle(
                  color: color, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
        onTap: onTap,
      ),
    );
  }
}
