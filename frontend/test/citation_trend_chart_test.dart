import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/papers/data/paper_models.dart';
import 'package:frontend/features/papers/presentation/paper_details_screen.dart';

void main() {
  testWidgets('citation trend chart summarises total and peak year', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CitationTrendChart(
            counts: [
              YearCount(year: 2022, citations: 3),
              YearCount(year: 2023, citations: 10),
              YearCount(year: 2024, citations: 0),
            ],
          ),
        ),
      ),
    );

    expect(
      find.text('13 citations since 2022 · peak 10 in 2023'),
      findsOneWidget,
    );
    expect(find.text('2022'), findsOneWidget);
    expect(find.text('2024'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
