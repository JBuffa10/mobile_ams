import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../api_client.dart';
import '../widgets/glass.dart';
import '../widgets/neon_ring.dart';
import 'home_screen.dart';
import 'video_timeline.dart';
import 'upload_and_timeline.dart';


const bg = Color(0xFF0D1214);

const metricColors = {
  'Strength': Color(0xFF9CFF6A),
  'Fluidity': Color(0xFF5BE4FF),
  'Power': Color(0xFFFFB86C),
  'Momentum': Color(0xFFB073FF),
};

const metricIcons = {
  'Strength': Icons.fitness_center,
  'Fluidity': Icons.water_drop,
  'Power': Icons.bolt,
  'Momentum': Icons.speed,
};

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool loading = true; Map data = {};
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final overview = await ApiClient.overview(); // <-- now DB-backed
      setState(() {
        data = overview;        // your widget already reads `data['cards']` etc.
        loading = false;
      });
    } catch (e) {
      // Optional: show error and still stop spinner
      setState(() => loading = false);
      // ignore: avoid_print
      print('Dashboard load error: $e');
      // Show a snackbar if you have a Scaffold
      // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load metrics')));
    }
  }


  Future<void> _logout(BuildContext context) async {
    await ApiClient.clearAuth();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: bg);
    return Theme(data: theme, child: Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [ IconButton(onPressed: ()=>_logout(context), icon: const Icon(Icons.logout)) ],
      ),
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: loading ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _HeroCard(),
            const SizedBox(height: 16),
            _RingAndList(data: data),
            const SizedBox(height: 16),
            _ActionTiles(),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    ));
  }
}

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          // Subtle neutral drop shadow only (no colored glow)
          const BoxShadow(
            color: Colors.black45,
            blurRadius: 18,
            spreadRadius: 0,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Glass(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          height: 140,
          child: Row(children:[
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text('The Next Gen', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('of your performance.', style: TextStyle(color: Colors.white70, fontSize: 16)),
              ],
            )),
            const SizedBox(width: 12),
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(colors: [neonA, neonB], begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [BoxShadow(color: neonA.withOpacity(.35), blurRadius: 24)],
              ),
            )
          ]),
        ),
      ),
    );
  }
}

class _RingAndList extends StatelessWidget {
  final Map data;
  const _RingAndList({required this.data});

  @override
  Widget build(BuildContext context) {
    // Safely read lists from `data`
    final List<Map<String, dynamic>> cards =
        (data['cards'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

    final List<Map<String, dynamic>> series =
        (data['series'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

    // Find the "Movement" card, fallback to value: 82
    final Map<String, dynamic> movementCard = cards.firstWhere(
      (c) => (c['title']?.toString().toLowerCase() ?? '').contains('movement'),
      orElse: () => const {'value': 82},
    );

    final double efficiency = _asNum(movementCard['value']).toDouble();

    // Delta from the 2nd card if present; else "+2"
    final String delta = (cards.length > 1)
        ? (cards[1]['value']?.toString() ?? '+2')
        : '+2';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 16,
            spreadRadius: 0,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Glass(
                child: Column(
                  children: [
                    NeonRing(
                      progress: (efficiency / 100.0).clamp(0.0, 1.0),
                      center: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Movement Efficiency',
                              style: TextStyle(color: Colors.white70)),
                          const SizedBox(height: 6),
                          Text(
                            efficiency.toStringAsFixed(0),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(delta, style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 7,
              child: Column(
                children: [
                  for (final s in series) ...[
                    _MetricRow(
                      name: s['name']?.toString() ?? 'Metric',
                      value: _lastPointValue(s).toString(),
                      series: _pointsAsDoubles(s),
                    ),
                    const SizedBox(height: 12),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- helpers ---

  // Safely parse numbers (int/double/String) -> num (defaults to 0)
  static num _asNum(dynamic v) {
    if (v is num) return v;
    if (v is String) return num.tryParse(v) ?? 0;
    return 0;
    }

  // Extract last y-value from s['points'] (defaults to 0)
  static num _lastPointValue(Map<String, dynamic> s) {
    final pts = (s['points'] as List?) ?? const [];
    if (pts.isEmpty) return 0;
    final last = pts.last;
    if (last is List && last.length > 1 && last[1] is num) return last[1] as num;
    if (last is List && last.length > 1) return _asNum(last[1]);
    return 0;
  }

  // Map s['points'] -> List<double> (y-values), filling invalids with 0.0
  static List<double> _pointsAsDoubles(Map<String, dynamic> s) {
    final pts = (s['points'] as List?) ?? const [];
    return pts.map<double>((p) {
      if (p is List && p.length > 1) {
        final v = p[1];
        return _asNum(v).toDouble();
      }
      return 0.0;
    }).toList();
  }
}


class _MetricRow extends StatelessWidget {
  final String name; final String value; final List<double> series;
  const _MetricRow({required this.name, required this.value, required this.series});
  @override
  Widget build(BuildContext context) {
    final color = metricColors[name] ?? Colors.white;
    final icon = metricIcons[name] ?? Icons.show_chart;
    return Glass(
      child: Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            color: color.withOpacity(0.18), borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        const Spacer(),
        SizedBox(width: 100, height: 34, child: LineChart(LineChartData(
          minX: 0, maxX: (series.length-1).toDouble(),
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [LineChartBarData(
            isCurved: true, dotData: const FlDotData(show: false), barWidth: 2,
            color: color, spots: series.asMap().entries.map((e)=>FlSpot(e.key.toDouble(), e.value)).toList(),
          )],
        ))),
        const SizedBox(width: 12),
        Text(value, style: const TextStyle(color: Colors.white70)),
      ]),
    );
  }
}




class _ActionTiles extends StatelessWidget {
  void _showDemo(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label is a demo-only tile.', style: const TextStyle(color: Colors.white)))
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, IconData icon, Color color, {VoidCallback? onTap, bool highlight=false}) => Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Glass(
          child: Container(
            height: 92,
            decoration: highlight ? BoxDecoration(
              gradient: LinearGradient(colors: [color, color.withOpacity(.8)]),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: color.withOpacity(.35), blurRadius: 24)],
            ) : null,
            child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: highlight ? Colors.black : color, size: 24),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(color: highlight ? Colors.black : Colors.white)),
            ])),
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          const BoxShadow(
            color: Colors.black45,
            blurRadius: 18,
            spreadRadius: 0,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.tealAccent.withOpacity(0.12),
            blurRadius: 30,
            spreadRadius: 1,
            offset: const Offset(10, 14),
          ),
        ],
      ),
      child: Row(children: [
        // AFTER
        tile('Upload Video', Icons.upload_file, const Color.fromARGB(255, 156, 255, 106), onTap: () {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UploadAndTimelineScreen()));
        }),
      // tile('Upload Video', Icons.upload_file, const Color.fromARGB(255, 156, 255, 106), onTap: ()=> _showDemo(context, 'Upload Video')),
      const SizedBox(width: 12),
      tile('Video Timeline', Icons.video_collection, const Color.fromARGB(255, 255, 171, 64), highlight: true, onTap: () {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VideoTimelineScreen()));
      }),
      const SizedBox(width: 12),
      tile('Video Library', Icons.video_library_outlined, const Color.fromARGB(255, 176, 115, 255), onTap: ()=> _showDemo(context, 'Video Library')),
      ]),
    );
  }
}
