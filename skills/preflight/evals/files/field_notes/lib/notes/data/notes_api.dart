import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class NotesApi {
  const NotesApi(this._dio);

  final Dio _dio;

  Future<void> save(String title, String body) async {
    final response = await _dio.post<void>(
      '/notes',
      data: {'title': title, 'body': body},
    );
    debugPrint('saved note "$title" (${response.statusCode})');
  }
}
