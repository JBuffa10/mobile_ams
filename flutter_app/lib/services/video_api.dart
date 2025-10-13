import 'package:dio/dio.dart';
import '../config/env.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../api_client.dart';

class UploadTicket {
  final String key;
  final String uploadUrl;
  UploadTicket({required this.key, required this.uploadUrl});
}

class VideoItem {
  final String key;
  final String playUrl;
  final int? size;
  final DateTime? lastModified;
  VideoItem({required this.key, required this.playUrl, this.size, this.lastModified});
}

class VideoApi {
  final int userId; 
  static final Dio _dio = Dio(BaseOptions(baseUrl: Env.apiBaseUrl));
  VideoApi(this.userId);

  Future<UploadTicket> createUploadUrl(DateTime dateTaken, {String contentType = 'video/mp4'}) async {
      final headers = await ApiClient.authHeaders(); // includes x-user-id
      final body = {
        'date_taken': dateTaken.toIso8601String().split('T').first, // YYYY-MM-DD
        'contentType': contentType, // <— keep this IF your backend expects camelCase
        // if your Lambda expects snake_case: use 'content_type'
      };

    final resp = await _dio.post(
      '/videos/uploads',
      data: body,
      options: Options(headers: {
        'Content-Type': 'application/json',
        'x-user-id': userId.toString(),                     // 👈 stringify only here
      }),
    );

    // Accept either camelCase or snake_case from backend
    final data = resp.data as Map;
    final key = (data['key'] ?? data['Key'])?.toString();
    final url = (data['uploadUrl'] ?? data['upload_url'])?.toString();

    if ((resp.statusCode == 200 || resp.statusCode == 201) && key != null && url != null) {
      return UploadTicket(key: key, uploadUrl: url);
    }

    // Surface auth and other errors so the spinner stops
    if (resp.statusCode == 401 || resp.statusCode == 403) {
      throw Exception('Not authorized. Please sign in again.');
    }
      throw Exception('Failed to create upload: ${resp.statusCode} ${resp.statusMessage} ${resp.data}');
    }

  /// data can be either Uint8List (web) or Stream<List<int>> (mobile/desktop)
  Future<void> putToS3(
    String uploadUrl,
    dynamic data, {
    int? contentLength,
    void Function(int, int)? onProgress,
    String contentType = 'video/mp4',
  }) async {
    final headers = <String, dynamic>{'Content-Type': contentType};
    if (!kIsWeb && contentLength != null) headers['Content-Length'] = contentLength;

    await Dio().put(
      uploadUrl,
      data: data,
      options: Options(
        headers: headers,
        followRedirects: false,
        validateStatus: (c) => c != null && c < 400,
      ),
      onSendProgress: onProgress,
    );
  }

  Future<List<VideoItem>> listByDate(DateTime date) async {
    final d = date.toIso8601String().split('T').first;
    final resp = await _dio.get(
      '/videos',
      queryParameters: {'date': d},
      options: Options(headers: {'x-user-id': userId}),
    );
    final list = (resp.data as List);
    return list.map((e) => VideoItem(
      key: e['key'],
      playUrl: e['playUrl'],
      size: e['size'],
      lastModified: e['lastModified'] != null ? DateTime.tryParse(e['lastModified']) : null,
    )).toList();
  }

  static Future<List<dynamic>> fetchVideos() async {
    final headers = await ApiClient.authHeaders(); // includes x-user-id
    final resp = await _dio.get('/videos', options: Options(headers: headers));

    if (resp.statusCode == 200) {
      final data = (resp.data is Map<String, dynamic>)
          ? resp.data as Map<String, dynamic>
          : <String, dynamic>{};
      return (data['videos'] as List?) ?? const [];
    }
    if (resp.statusCode == 401 || resp.statusCode == 403) {
      throw Exception('Not authorized. Please sign in again.');
    }
    throw Exception('Failed to load videos: ${resp.statusCode}');
  }
}
