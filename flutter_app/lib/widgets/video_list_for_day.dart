import 'package:flutter/material.dart';
import '../services/video_api.dart';
import 'video_player_screen.dart';

class VideoListForDay extends StatefulWidget {
  final VideoApi api;
  final DateTime date;
  const VideoListForDay({super.key, required this.api, required this.date});

  @override
  State<VideoListForDay> createState() => _VideoListForDayState();
}

class _VideoListForDayState extends State<VideoListForDay> {
  late Future<List<VideoItem>> _future;

  @override
  void didUpdateWidget(covariant VideoListForDay old) {
    super.didUpdateWidget(old);
    if (old.date != widget.date) {
      _future = widget.api.listByDate(widget.date);
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _future = widget.api.listByDate(widget.date);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<VideoItem>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snap.data ?? [];
        if (items.isEmpty) return const Text('No videos for this day');
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 16),
          itemBuilder: (_, i) {
            final v = items[i];
            return ListTile(
              title: Text(v.key.split('/').last),
              subtitle: v.lastModified != null ? Text('Uploaded ${v.lastModified}') : null,
              trailing: IconButton(
                icon: const Icon(Icons.play_circle),
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => VideoPlayerScreen(url: v.playUrl),
                  ));
                },
              ),
            );
          },
        );
      },
    );
  }
}
