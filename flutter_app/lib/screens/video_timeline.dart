
import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../services/video_api.dart';
import '../api_client.dart';                  // for ApiClient.userId
import '../widgets/video_list_for_day.dart';  // list UI for a day's videos


const Color bg = Color(0xFF0D1214);
const Color accent = Colors.yellowAccent;
const Color presenceAccent = Colors.orangeAccent; // soft orange highlight for days with videos

class VideoTimelineScreen extends StatefulWidget {
  const VideoTimelineScreen({super.key});

  @override
  State<VideoTimelineScreen> createState() => _VideoTimelineScreenState();
}

class _VideoTimelineScreenState extends State<VideoTimelineScreen> {
  // Month navigation + selection
  late int _selectedYear;
  late int _selectedMonth; // 1-12
  late List<DateTime> dates; // all days of the selected month
  DateTime? selected; // selected day

  VideoApi? _api; // user-scoped API client
  // Month-wide presence map: which dates have videos
  Set<String> _daysWithVideos = <String>{};
  bool _loadingPresence = false;
  final Map<String, List<VideoItem>> _cache = {}; // cache per YYYY-MM-DD
  

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    dates = _daysInMonth(_selectedYear, _selectedMonth);
    // Default select today if within the visible month
    final hasToday = dates.any((d) => d.year == now.year && d.month == now.month && d.day == now.day);
    selected = hasToday ? DateTime(now.year, now.month, now.day) : null;
    _initApi();
  }

  Future<void> _initApi() async {
    final uid = await ApiClient.userId;
    if (!mounted) return;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not signed in')),
      );
      return;
    }
    setState(() => _api = CachingVideoApi(uid, _cache));
    // After API is ready, load presence for current month
    await _loadMonthVideoPresence();
  }

  List<DateTime> _daysInMonth(int year, int month) {
    final first = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0).day; // day 0 of next month = last day previous
    return List.generate(lastDay, (i) => DateTime(year, month, i + 1));
  }

  void _setMonth(int year, int month) {
    setState(() {
      _selectedYear = year;
      _selectedMonth = month;
      dates = _daysInMonth(_selectedYear, _selectedMonth);
      // Keep selection if still within the same Y/M; otherwise clear
      if (selected == null ||
          selected!.year != _selectedYear ||
          selected!.month != _selectedMonth) {
        selected = null;
      }
      // Clear presence while reloading
      _daysWithVideos = <String>{};
      _loadingPresence = true;
    });
    // Kick off presence load for the new month
    _loadMonthVideoPresence();
  }

  void _shiftMonth(int delta) {
    final y = _selectedYear;
    final m = _selectedMonth;
    final newMonth = m + delta;
    final newYear = y + ((newMonth - 1) ~/ 12);
    final normalizedMonth = ((newMonth - 1) % 12) + 1;
    _setMonth(newYear, normalizedMonth);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: bg);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Video Timeline'),
        ),
        body: _api == null
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: SingleChildScrollView(
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Glass(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Month/Year navigation controls
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Previous month',
                              onPressed: () => _shiftMonth(-1),
                              icon: const Icon(Icons.chevron_left, color: Colors.white70),
                            ),
                            const SizedBox(width: 4),
                            _MonthDropdown(
                              month: _selectedMonth,
                              onChanged: (m) => _setMonth(_selectedYear, m),
                            ),
                            const SizedBox(width: 8),
                            _YearDropdown(
                              year: _selectedYear,
                              onChanged: (y) => _setMonth(y, _selectedMonth),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Next month',
                              onPressed: () => _shiftMonth(1),
                              icon: const Icon(Icons.chevron_right, color: Colors.white70),
                            ),
                            const Spacer(),
                            const Text('Timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                            const SizedBox(width: 8),
                            if (_loadingPresence)
                              const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const _WeekdayHeaders(),
                        const SizedBox(height: 8),
                        _MonthGrid(
                          dates: dates,
                          selected: selected,
                          onSelect: (d) => setState(() => selected = d),
                          hasVideosKeys: _daysWithVideos,
                          keyForDate: _dateKey,
                        ),
                        const SizedBox(height: 16),
                        Glass(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (selected != null)
                                  Text(
                                    'Your videos on ${_fmt(selected!)}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  )
                                else
                                  Text(
                                    'Pick a date in ${_month(_selectedMonth)} $_selectedYear',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                if (selected != null)
                                  VideoListForDay(api: _api!, date: selected!)
                                else
                                  const Text(
                                    'Select a date on the timeline to see your videos.',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Glass(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.video_collection_outlined, size: 42, color: Colors.white.withOpacity(.9)),
                          const SizedBox(height: 10),
                          Text(
                            selected == null
                                ? 'Select a date'
                                : 'No videos for ${_fmt(selected!)}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 6),
                          const Text('This is a demo of the timeline view.', style: TextStyle(color: Colors.white30)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ),
      ),
    );
  }

  String _fmt(DateTime d) {
    final m = _month(d.month);
    return '$m ${d.day}, ${d.year}';
  }

  String _month(int m) {
    const names = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return names[m-1];
  }

  String _dateKey(DateTime d) {
    // Use local date YYYY-MM-DD to match server query
    return d.toIso8601String().split('T').first;
  }

  Future<void> _loadMonthVideoPresence() async {
    if (_api == null) return;
    final year = _selectedYear;
    final month = _selectedMonth;
    final monthDates = List<DateTime>.from(dates);
    setState(() => _loadingPresence = true);

    final found = <String>{};

    // Process in small batches to avoid hammering the API
    const batchSize = 6;
    for (var i = 0; i < monthDates.length; i += batchSize) {
      final batch = monthDates.sublist(i, i + batchSize > monthDates.length ? monthDates.length : i + batchSize);
      final results = await Future.wait(batch.map((d) async {
        try {
          final items = await _api!.listByDate(d);
          final k = _dateKey(d);
          // Populate cache explicitly in case base API skipped storing
          _cache[k] = items;
          return items.isNotEmpty ? k : null;
        } catch (_) {
          return null;
        }
      }));
      for (final k in results) {
        if (k != null) found.add(k);
      }
      // If user navigated away to another month during load, abort
      if (!mounted || _selectedYear != year || _selectedMonth != month) {
        return;
      }
      // Optionally update incrementally
      if (found.isNotEmpty) {
        setState(() {
          _daysWithVideos = {...found};
        });
      }
    }

    if (!mounted) return;
    setState(() {
      _daysWithVideos = found;
      _loadingPresence = false;
    });
  }
}

// Simple caching wrapper so repeated per-day loads reuse results
class CachingVideoApi extends VideoApi {
  final Map<String, List<VideoItem>> cache;
  CachingVideoApi(int userId, this.cache) : super(userId);

  @override
  Future<List<VideoItem>> listByDate(DateTime date) async {
    final k = date.toIso8601String().split('T').first;
    final existing = cache[k];
    if (existing != null) return existing;
    final items = await super.listByDate(date);
    cache[k] = items;
    return items;
  }
}

class _DatePill extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;
  final double? width;
  final bool hasVideos;
  const _DatePill({required this.date, required this.selected, required this.onTap, this.width, this.hasVideos = false});

  @override
  Widget build(BuildContext context) {
    final day = date.day.toString().padLeft(2, '0');
    final month = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][date.month-1];
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: width ?? 86,
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(colors: [accent, accent.withOpacity(.7)])
              : null,
          border: Border.all(
            color: selected
                ? Colors.transparent
                : (hasVideos ? presenceAccent.withOpacity(.7) : Colors.white.withOpacity(.1)),
            width: hasVideos && !selected ? 1.5 : 1,
          ),
          color: selected ? null : Colors.white.withOpacity(.03),
          borderRadius: BorderRadius.circular(18),
          boxShadow: selected
              ? [BoxShadow(color: accent.withOpacity(.35), blurRadius: 20, spreadRadius: -4)]
              : const [],
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(month, style: TextStyle(color: selected ? Colors.black87 : Colors.white70)),
            const SizedBox(height: 6),
            Text(day, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: selected ? Colors.black : Colors.white)),
            const SizedBox(height: 6),
            // Presence indicator: show a small dot when there are videos on this day
            if (hasVideos)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: selected ? Colors.black87 : presenceAccent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: presenceAccent.withOpacity(.5), blurRadius: selected ? 0 : 6, spreadRadius: selected ? 0 : -1),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthDropdown extends StatelessWidget {
  final int month; // 1-12
  final ValueChanged<int> onChanged;
  const _MonthDropdown({required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const names = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(.1)),
      ),
      child: DropdownButton<int>(
        value: month,
        dropdownColor: const Color(0xFF1A1F21),
        underline: const SizedBox.shrink(),
        iconEnabledColor: Colors.white70,
        style: const TextStyle(color: Colors.white),
        items: List.generate(12, (i) {
          final m = i + 1;
          return DropdownMenuItem(
            value: m,
            child: Text(names[i]),
          );
        }),
        onChanged: (m) {
          if (m != null) onChanged(m);
        },
      ),
    );
  }
}

class _YearDropdown extends StatelessWidget {
  final int year;
  final ValueChanged<int> onChanged;
  const _YearDropdown({required this.year, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final nowYear = DateTime.now().year;
    final years = List.generate(15, (i) => nowYear - i); // last 15 years
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(.1)),
      ),
      child: DropdownButton<int>(
        value: year,
        dropdownColor: const Color(0xFF1A1F21),
        underline: const SizedBox.shrink(),
        iconEnabledColor: Colors.white70,
        style: const TextStyle(color: Colors.white),
        items: years
            .map((y) => DropdownMenuItem(value: y, child: Text(y.toString())))
            .toList(),
        onChanged: (y) {
          if (y != null) onChanged(y);
        },
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final List<DateTime> dates; // assumes all dates belong to same month
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final Set<String> hasVideosKeys;
  final String Function(DateTime) keyForDate;
  const _MonthGrid({required this.dates, required this.selected, required this.onSelect, required this.hasVideosKeys, required this.keyForDate});

  @override
  Widget build(BuildContext context) {
    if (dates.isEmpty) return const SizedBox.shrink();
    final first = dates.first;
    // Sunday-start index: 0 for Sunday, 1 for Monday, ... 6 for Saturday
    final startOffset = first.weekday % 7;
    final total = startOffset + dates.length;
    final trailing = (7 - (total % 7)) % 7;
    final itemCount = total + trailing;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.1,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index < startOffset || index >= startOffset + dates.length) {
          // Empty filler for days outside this month
          return Opacity(
            opacity: 0.15,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.03),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(.06)),
              ),
            ),
          );
        }
        final dayIndex = index - startOffset;
        final d = dates[dayIndex];
        final isSel = selected != null &&
            d.year == selected!.year &&
            d.month == selected!.month &&
            d.day == selected!.day;
        final hasVideos = hasVideosKeys.contains(keyForDate(d));
        return _DatePill(
          date: d,
          selected: isSel,
          onTap: () => onSelect(d),
          width: double.infinity,
          hasVideos: hasVideos,
        );
      },
    );
  }
}

class _WeekdayHeaders extends StatelessWidget {
  const _WeekdayHeaders();

  @override
  Widget build(BuildContext context) {
    const names = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
    return Row(
      children: List.generate(7, (i) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: i == 0 || i == 6 ? 0 : 4),
            child: Center(
              child: Text(
                names[i],
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
