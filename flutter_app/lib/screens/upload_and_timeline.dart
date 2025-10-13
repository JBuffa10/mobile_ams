import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/glass.dart';
import '../api_client.dart';
import '../services/video_api.dart';
import '../widgets/video_uploader.dart';
import '../widgets/video_list_for_day.dart';

const Color bg = Color(0xFF0D1214);

class UploadAndTimelineScreen extends StatefulWidget {
  const UploadAndTimelineScreen({super.key});

  @override
  State<UploadAndTimelineScreen> createState() => _UploadAndTimelineScreenState();
}

class _UploadAndTimelineScreenState extends State<UploadAndTimelineScreen> {
  DateTime _selectedDate = DateTime.now();
  VideoApi? _api;

  @override
  void initState() {
    super.initState();
    _initApi();
  }

  Future<void> _initApi() async {
    final uid = await ApiClient.userId;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not signed in')));
        Navigator.of(context).pop();
      }
      return;
    }
    const String base = String.fromEnvironment('API_BASE_URL');
    if (base.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Missing API_BASE_URL')));
      }
    }
    setState(() => _api = VideoApi(uid));
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: bg);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Upload & Timeline')),
        body: _api == null
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                minimum: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Glass(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Upload a video', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              const SizedBox(height: 8),
                              VideoUploader(api: _api!, onUploaded: () => setState(() {})),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Glass(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text('Videos on ${DateFormat.yMMMd().format(_selectedDate)}',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                const Spacer(),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _selectedDate,
                                      firstDate: DateTime(2015),
                                      lastDate: DateTime.now(),
                                    );
                                    if (picked != null) setState(() => _selectedDate = picked);
                                  },
                                  icon: const Icon(Icons.event),
                                  label: const Text('Change date'),
                                ),
                              ]),
                              const SizedBox(height: 8),
                              VideoListForDay(api: _api!, date: _selectedDate),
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
}
