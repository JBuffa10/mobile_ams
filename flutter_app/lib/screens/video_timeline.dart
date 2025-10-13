
import 'package:flutter/material.dart';
import '../widgets/glass.dart';
import '../services/video_api.dart';
import '../api_client.dart';                  // for ApiClient.userId
import '../widgets/video_list_for_day.dart';  // list UI for a day's videos


const Color bg = Color(0xFF0D1214);
const Color accent = Colors.yellowAccent;

class VideoTimelineScreen extends StatefulWidget {
  const VideoTimelineScreen({super.key});

  @override
  State<VideoTimelineScreen> createState() => _VideoTimelineScreenState();
}

class _VideoTimelineScreenState extends State<VideoTimelineScreen> {
  // Demo dates: chronological left to right
  final List<DateTime> dates = List.generate(12, (i) => DateTime.now().subtract(Duration(days: (11 - i))));
  DateTime? selected;

  VideoApi? _api; // <-- NEW
  

  @override
  void initState() {
    super.initState();
    selected = dates.isNotEmpty ? dates.last : null;
    _initApi(); // <-- NEW
  }

  Future<void> _initApi() async {              // <-- NEW
    final uid = await ApiClient.userId;
    if (!mounted) return;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not signed in')),
      );
      return;
    }
    setState(() => _api = VideoApi(uid));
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
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Glass(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 90,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: dates.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final d = dates[index];
                              final isSel = selected != null &&
                                  d.year == selected!.year &&
                                  d.month == selected!.month &&
                                  d.day == selected!.day;
                              return _DatePill(
                                date: d,
                                selected: isSel,
                                onTap: () => setState(() => selected = d),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        Glass(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your videos on ${_fmt(selected ?? DateTime.now())}',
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
                  Expanded(
                    child: Glass(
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
                  ),
                ],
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
}

class _DatePill extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;
  const _DatePill({required this.date, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final day = date.day.toString().padLeft(2, '0');
    final month = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][date.month-1];
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 86,
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(colors: [accent, accent.withOpacity(.7)])
              : null,
          border: Border.all(color: Colors.white.withOpacity(.1)),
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
          ],
        ),
      ),
    );
  }
}
