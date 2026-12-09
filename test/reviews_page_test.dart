import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/reviews/review.dart';
import 'package:swapify_mobile/features/reviews/screens/reviews_page.dart';

void main() {
  testWidgets('filters received reviews and loads given reviews', (
    tester,
  ) async {
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/reviews/given/');
        return http.Response(
          jsonEncode([
            {
              'author': 'me',
              'recipient': 'alex',
              'rating': 4,
              'comment': 'Good swap',
            },
          ]),
          200,
        );
      }),
    );
    final received = [
      Review.fromJson({'author': 'sam', 'rating': 5, 'comment': 'Great swap'}),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewsPage(reviews: received, api: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Great swap'), findsOneWidget);
    await tester.tap(find.text('Given'));
    await tester.pumpAndSettle();
    expect(find.text('Good swap'), findsOneWidget);
    expect(find.text('alex'), findsOneWidget);
    expect(find.text('Great swap'), findsNothing);
    await tester.tap(find.text('5 stars (0)'));
    await tester.pumpAndSettle();
    expect(find.text('No reviews yet.'), findsOneWidget);
  });
}
