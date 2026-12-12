import 'package:dio/dio.dart';
import 'package:field_notes/notes/data/notes_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  group(NotesApi, () {
    test('posts the note', () async {
      final dio = _MockDio();
      when(
        () => dio.post<void>(any(), data: any(named: 'data')),
      ).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(), statusCode: 201),
      );
      await NotesApi(dio).save('Roof', 'Loose flashing');
      verify(() => dio.post<void>('/notes', data: any(named: 'data'))).called(1);
    });
  });
}
