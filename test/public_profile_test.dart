import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/profile/screens/public_profile_page.dart';

void main() {
  testWidgets('public profile uses profile and review data', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/clothing/')) {
          expect(request.url.path, '/api/v1/profiles/alex/clothing/');
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'owner': 'alex',
                  'name': 'Knit jacket',
                  'size': 'M',
                  'type': 'tops',
                },
                {'owner': 'someone', 'name': 'Other item'},
              ],
              'next': null,
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/reviews/')) {
          return http.Response(
            jsonEncode([
              {
                'author': 'sam',
                'rating': 4,
                'comment': 'Lovely swap',
                'created_at': '2026-01-01T00:00:00Z',
              },
            ]),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'username': 'alex',
            'display_name': 'Alex',
            'city': 'Depok',
            'bio': 'Hello',
            'preferences': ['tops'],
            'completed_swaps': 7,
            'listed_count': 1,
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PublicProfilePage(api: client, username: 'alex'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('Rating (1)'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Listed'), findsOneWidget);
    expect(find.text('Depok'), findsWidgets);
    expect(find.text('Knit jacket'), findsOneWidget);
    expect(find.text('Other item'), findsNothing);
    await tester.ensureVisible(find.text('Lovely swap'));
    expect(find.text('Lovely swap'), findsOneWidget);
  });
}
