import 'package:dio/dio.dart';
import 'package:trailmate/config/app_config.dart';

class TrailsApi {
  TrailsApi({Dio? dio})
    : _dio = dio ?? Dio(BaseOptions(baseUrl: AppConfig.current.apiBaseUrl));

  final Dio _dio;

  Future<List<Map<String, dynamic>>> search(String query) async {
    final response = await _dio.get<List<dynamic>>(
      '/trails',
      queryParameters: {'q': query},
    );
    return response.data!.cast<Map<String, dynamic>>();
  }
}
