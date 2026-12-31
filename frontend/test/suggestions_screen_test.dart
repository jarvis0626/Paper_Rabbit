import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/library/suggestions_screen.dart';
import 'package:frontend/features/papers/data/paper_repository.dart';

Future<void> _open(WidgetTester tester, List<Object?> reply) async {
  final dio = Dio(BaseOptions(baseUrl: 'http://paper-rabbit.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        expect(options.path, '/api/library/suggestions');
        handler.resolve(
          Response<List<Object?>>(requestOptions: options, data: reply),
        );
      },
    ),
  );
  addTearDown(dio.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: const MaterialApp(home: SuggestionsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('says which saved papers point to a suggestion', (tester) async {
    await _open(tester, [
      {
        'paper': {'id': 'W1', 'title': 'Old classic'},
        'kind': 'FOUNDATION',
        'because': [
          {'title': 'A'},
          {'title': 'B'},
          {'title': 'C'},
        ],
      },
      {
        'paper': {'id': 'W2', 'title': 'Fresh result'},
        'kind': 'RECENT',
        'because': [
          {'title': 'A'},
          {'title': 'B'},
        ],
      },
    ]);
    expect(find.text('Your papers build on these'), findsOneWidget);
    expect(find.text('Old classic'), findsOneWidget);
    expect(
      find.text('Cited by 3 of your saved papers: “A”, “B” and 1 more'),
      findsOneWidget,
    );
    expect(find.text('Cites 2 of your saved papers: “A”, “B”'), findsOneWidget);
  });

  testWidgets('explains an empty list', (tester) async {
    await _open(tester, const []);
    expect(find.textContaining('save a few papers'), findsOneWidget);
  });
}
