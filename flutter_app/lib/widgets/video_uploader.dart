import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/video_api.dart';
import 'package:flutter/foundation.dart' show kIsWeb;


class VideoUploader extends StatefulWidget {
  final VideoApi api;
  final void Function()? onUploaded; // call to refresh timeline
  const VideoUploader({super.key, required this.api, this.onUploaded});

  @override
  State<VideoUploader> createState() => _VideoUploaderState();
}

class _VideoUploaderState extends State<VideoUploader> {
  DateTime _dateTaken = DateTime.now();
  double _progress = 0;
  bool _busy = false;

  Future<void> _pickAndUpload() async {
    // On web we must use `withData: true` so we get `bytes`
    final res = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
      withData: kIsWeb,        // <-- true on web, false elsewhere
      withReadStream: !kIsWeb, // <-- non-web can stream from disk
    );
    if (res == null || res.files.isEmpty) return;

    final file = res.files.single;
    const contentType = 'video/mp4';

    setState(() { _busy = true; _progress = 0; });

    try {
      final ticket = await widget.api.createUploadUrl(_dateTaken, contentType: contentType);

      if (kIsWeb) {
        // WEB: no `path`, use bytes
        final bytes = file.bytes!;
        // You can send bytes directly; a small stream also works:
        await widget.api.putToS3(
          ticket.uploadUrl,
          bytes,
          contentLength: bytes.length,
          onProgress: (sent, total) => setState(() => _progress = total == 0 ? 0 : sent / total),
          contentType: contentType,
        );
      } else {
        // MOBILE/DESKTOP: stream from file path
        final f = File(file.path!);            // <-- safe here (not on web)
        final len = await f.length();
        await widget.api.putToS3(
          ticket.uploadUrl,
          f.openRead(),                        // Stream<List<int>>
          contentLength: len,
          onProgress: (sent, total) => setState(() => _progress = total == 0 ? 0 : sent / total),
          contentType: contentType,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upload complete')));
        widget.onUploaded?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed:  $e')));
      }
    } finally {
      if (mounted) setState(() { _busy = false; });
    }
  }


  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Date taken: ${df.format(_dateTaken)}'),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: _busy ? null : () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _dateTaken,
                  firstDate: DateTime(2015),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _dateTaken = picked);
              },
              child: const Text('Change'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _busy ? null : _pickAndUpload,
          icon: const Icon(Icons.cloud_upload),
          label: const Text('Upload video'),
        ),
        if (_busy) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: LinearProgressIndicator(value: _progress == 0 ? null : _progress),
        ),
      ],
    );
  }
}
