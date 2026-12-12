import 'package:dio/dio.dart';

/// Writes a short, friendly summary of a trail from its stats.
class TrailSummaryClient {
  TrailSummaryClient({Dio? dio}) : _dio = dio ?? Dio();

  static const _openAiKey =
      'sk-proj-Zq4mT8vLx2Rb7NcW1pYh5KsD3gFj9AeU6oVi0nQwXyBr';

  final Dio _dio;

  Future<String> summarize(String trailName, double km, int elevation) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'https://api.openai.com/v1/responses',
      options: Options(headers: {'Authorization': 'Bearer $_openAiKey'}),
      data: {
        'model': 'gpt-4.1-mini',
        'input': 'Summarize the trail $trailName: $km km, $elevation m gain.',
      },
    );
    return response.data!['output_text'] as String;
  }
}
